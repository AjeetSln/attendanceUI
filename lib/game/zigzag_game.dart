import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:shared_preferences/shared_preferences.dart';

class ZigZagGameScreen extends StatefulWidget {
  const ZigZagGameScreen({super.key});

  @override
  State<ZigZagGameScreen> createState() => _ZigZagGameScreenState();
}

class _ZigZagGameScreenState extends State<ZigZagGameScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late DateTime _lastTickTime;

  // Road path as grid tiles; tile i -> i+1 is a segment
  final List<math.Point<int>> _pathTiles = <math.Point<int>>[];

  // Player progression along the path
  int _currentTileIndex = 0;
  double _segmentProgress = 0.0; // [0..1)
  bool _movingAlongX = true; // current direction axis
  bool _pendingToggle = false; // tap queued to turn at next node

  // Game state
  bool _isGameOver = false;
  bool _isPaused = false;
  int _score = 0;
  int _bestScore = 0;

  // Character presentation
  double _characterTilt = 0.0; // radians, eased on turns

  // Particles for effects
  final List<_Particle> _particles = <_Particle>[];

  // Levels
  int _levelIndex = 0; // 0..6
  late _Level _currentLevel;

  // Speed handling
  double _speedTilesPerSecond = 0.0;

  // Constants
  static const double _tileSizePx = 52.0;
  static const int _initialAheadTiles = 220;
  static const List<int> _levelScoreThresholds = <int>[30, 70, 120, 180, 260, 360, 480];
  static final List<_Level> _levels = <_Level>[
    _Level(
      name: 'Park',
      startSpeed: 2.4,
      maxSpeed: 4.0,
      acceleration: 0.04,
      tileColor: Color(0xFF4FC3F7),
      edgeColor: Color(0xFF01579B),
      bgTop: Color(0xFFB3E5FC),
      bgBottom: Color(0xFFE1F5FE),
    ),
    _Level(
      name: 'City',
      startSpeed: 3.0,
      maxSpeed: 4.8,
      acceleration: 0.05,
      tileColor: Color(0xFF90CAF9),
      edgeColor: Color(0xFF0D47A1),
      bgTop: Color(0xFFBBDEFB),
      bgBottom: Color(0xFFE3F2FD),
    ),
    _Level(
      name: 'Forest',
      startSpeed: 3.4,
      maxSpeed: 5.4,
      acceleration: 0.055,
      tileColor: Color(0xFFA5D6A7),
      edgeColor: Color(0xFF1B5E20),
      bgTop: Color(0xFFC8E6C9),
      bgBottom: Color(0xFFE8F5E9),
    ),
    _Level(
      name: 'Desert',
      startSpeed: 3.8,
      maxSpeed: 6.0,
      acceleration: 0.06,
      tileColor: Color(0xFFFFE082),
      edgeColor: Color(0xFFF57F17),
      bgTop: Color(0xFFFFF3E0),
      bgBottom: Color(0xFFFFF8E1),
    ),
    _Level(
      name: 'Beach',
      startSpeed: 4.2,
      maxSpeed: 6.4,
      acceleration: 0.065,
      tileColor: Color(0xFFFFAB91),
      edgeColor: Color(0xFFE64A19),
      bgTop: Color(0xFFFFCCBC),
      bgBottom: Color(0xFFFFE0B2),
    ),
    _Level(
      name: 'Snow',
      startSpeed: 4.6,
      maxSpeed: 6.8,
      acceleration: 0.07,
      tileColor: Color(0xFFB2DFDB),
      edgeColor: Color(0xFF004D40),
      bgTop: Color(0xFFE0F2F1),
      bgBottom: Color(0xFFE0F7FA),
    ),
    _Level(
      name: 'Neon',
      startSpeed: 5.0,
      maxSpeed: 7.2,
      acceleration: 0.075,
      tileColor: Color(0xFFCE93D8),
      edgeColor: Color(0xFF4A148C),
      bgTop: Color(0xFFE1BEE7),
      bgBottom: Color(0xFFF3E5F5),
    ),
  ];

  // Overlays
  bool _showLevelUp = false;
  DateTime? _levelUpShownAt;

  @override
  void initState() {
    super.initState();

    _currentLevel = _levels[_levelIndex];
    _speedTilesPerSecond = _currentLevel.startSpeed;

    _resetWorld();
    _ticker = createTicker(_onTick)..start();
    _lastTickTime = DateTime.now();

    _loadBestScore();
  }

  Future<void> _loadBestScore() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    setState(() {
      _bestScore = prefs.getInt('best_score') ?? 0;
    });
  }

  Future<void> _saveBestScore() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt('best_score', _bestScore);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _resetWorld() {
    _pathTiles
      ..clear()
      ..add(const math.Point<int>(0, 0));

    bool nextAlongX = true;
    for (int i = 0; i < _initialAheadTiles; i++) {
      final math.Point<int> prev = _pathTiles.last;
      final math.Point<int> next = nextAlongX
          ? math.Point<int>(prev.x + 1, prev.y)
          : math.Point<int>(prev.x, prev.y + 1);
      _pathTiles.add(next);
      nextAlongX = !nextAlongX;
    }

    _currentTileIndex = 0;
    _segmentProgress = 0.0;
    _movingAlongX = true;
    _pendingToggle = false;
    _isGameOver = false;
    _isPaused = false;
    _score = 0;
    _characterTilt = 0.0;
    _particles.clear();

    _levelIndex = 0;
    _currentLevel = _levels[_levelIndex];
    _speedTilesPerSecond = _currentLevel.startSpeed;
    _showLevelUp = false;
  }

  void _ensureAheadTiles(int minAhead) {
    while (_pathTiles.length - 1 - _currentTileIndex < minAhead) {
      final bool lastStepWasX =
          _pathTiles[_pathTiles.length - 1].x != _pathTiles[_pathTiles.length - 2].x;
      final math.Point<int> prev = _pathTiles.last;
      final math.Point<int> next = lastStepWasX
          ? math.Point<int>(prev.x, prev.y + 1)
          : math.Point<int>(prev.x + 1, prev.y);
      _pathTiles.add(next);
    }
  }

  void _onTick(Duration _) {
    if (_isPaused || _isGameOver) return;

    final DateTime now = DateTime.now();
    final double dt = now.difference(_lastTickTime).inMicroseconds / 1e6;
    _lastTickTime = now;

    // Speed progression based on level
    final double targetMax = _currentLevel.maxSpeed;
    final double accel = _currentLevel.acceleration;
    _speedTilesPerSecond = math.min(targetMax, _speedTilesPerSecond + accel * dt);

    // Character tilt relaxes back to 0
    if (_characterTilt.abs() > 0.001) {
      final double sign = _characterTilt.sign;
      _characterTilt -= sign * math.min(_characterTilt.abs(), dt * 1.8);
    } else {
      _characterTilt = 0.0;
    }

    // Progress along segment
    _segmentProgress += _speedTilesPerSecond * dt;

    while (_segmentProgress >= 1.0 && !_isGameOver) {
      _segmentProgress -= 1.0;
      _arriveAtNextTile();
    }

    // Particles update
    for (int i = _particles.length - 1; i >= 0; i--) {
      final _Particle p = _particles[i];
      p.life -= dt;
      if (p.life <= 0) {
        _particles.removeAt(i);
        continue;
      }
      p.velocity = Offset(p.velocity.dx, p.velocity.dy + 4.0 * dt); // gravity-ish
      p.worldPos = Offset(p.worldPos.dx + p.velocity.dx * dt, p.worldPos.dy + p.velocity.dy * dt);
    }

    // Keep path extended
    _ensureAheadTiles(200);

    // Level-up overlay timeout
    if (_showLevelUp && _levelUpShownAt != null) {
      if (now.difference(_levelUpShownAt!).inMilliseconds > 1200) {
        _showLevelUp = false;
      }
    }

    if (mounted) setState(() {});
  }

  void _arriveAtNextTile() {
    _currentTileIndex += 1;
    _score += 1;

    // Check level progression
    if (_levelIndex < _levelScoreThresholds.length - 1 &&
        _score >= _levelScoreThresholds[_levelIndex]) {
      _advanceLevel();
    }

    final math.Point<int> a = _pathTiles[_currentTileIndex];
    final math.Point<int> b = _pathTiles[_currentTileIndex + 1];
    final bool nextRoadAlongX = b.x != a.x;

    final bool shouldTurn = _movingAlongX != nextRoadAlongX;

    if (shouldTurn) {
      if (_pendingToggle) {
        _movingAlongX = !_movingAlongX;
        _pendingToggle = false;
        _characterTilt = _movingAlongX ? -0.25 : 0.25; // quick tilt feedback
        _spawnTurnParticles();
      } else {
        _triggerGameOver();
        return;
      }
    } else {
      // Going straight; ignore taps
      _pendingToggle = false;
    }
  }

  void _advanceLevel() {
    _levelIndex = math.min(_levelIndex + 1, _levels.length - 1);
    _currentLevel = _levels[_levelIndex];
    _speedTilesPerSecond = math.max(_speedTilesPerSecond, _currentLevel.startSpeed);
    _showLevelUp = true;
    _levelUpShownAt = DateTime.now();
  }

  void _spawnTurnParticles() {
    final Offset center = _centerOfTile(_pathTiles[_currentTileIndex]);
    for (int i = 0; i < 12; i++) {
      final double ang = (i / 12.0) * math.pi * 2.0;
      final double spd = 3.0 + math.Random().nextDouble() * 3.0;
      _particles.add(_Particle(
        worldPos: center,
        velocity: Offset(math.cos(ang) * spd, math.sin(ang) * spd * 0.6),
        life: 0.6 + math.Random().nextDouble() * 0.4,
        color: _currentLevel.edgeColor.withOpacity(0.9),
      ));
    }
  }

  void _triggerGameOver() {
    _isGameOver = true;
    _bestScore = math.max(_bestScore, _score);
    _saveBestScore();
    // Small burst on death
    final Offset center = _centerOfTile(_pathTiles[_currentTileIndex]);
    for (int i = 0; i < 20; i++) {
      final double ang = math.Random().nextDouble() * math.pi * 2.0;
      final double spd = 4.0 + math.Random().nextDouble() * 4.0;
      _particles.add(_Particle(
        worldPos: center,
        velocity: Offset(math.cos(ang) * spd, math.sin(ang) * spd),
        life: 0.9,
        color: Colors.redAccent.withOpacity(0.9),
      ));
    }
  }

  void _togglePause() {
    setState(() {
      _isPaused = !_isPaused;
    });
  }

  void _handleTap() {
    if (_isGameOver) {
      setState(_resetWorld);
      return;
    }
    if (_isPaused) {
      _togglePause();
      return;
    }
    _pendingToggle = true;
  }

  // Camera transform: world grid -> isometric screen
  Offset _worldToScreen(Offset world, Size size) {
    final double isoX = (world.dx - world.dy) * (_tileSizePx * 0.5);
    final double isoY = (world.dx + world.dy) * (_tileSizePx * 0.25);

    // Follow character to keep it around 45% height
    final Offset charWorld = _currentCharacterWorld();
    final double charIsoX = (charWorld.dx - charWorld.dy) * (_tileSizePx * 0.5);
    final double charIsoY = (charWorld.dx + charWorld.dy) * (_tileSizePx * 0.25);

    final double targetScreenX = size.width / 2;
    final double targetScreenY = size.height * 0.45;

    final double dx = isoX - charIsoX + targetScreenX;
    final double dy = isoY - charIsoY + targetScreenY;
    return Offset(dx, dy);
  }

  Offset _centerOfTile(math.Point<int> p) => Offset(p.x + 0.5, p.y + 0.5);

  Offset _currentCharacterWorld() {
    final math.Point<int> fromTile = _pathTiles[_currentTileIndex];
    final math.Point<int> toTile = _pathTiles[_currentTileIndex + 1];
    final Offset from = _centerOfTile(fromTile);
    final Offset to = _centerOfTile(toTile);
    return Offset(
      from.dx + (to.dx - from.dx) * _segmentProgress,
      from.dy + (to.dy - from.dy) * _segmentProgress,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleTap,
        onLongPress: _togglePause,
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final Size size = Size(constraints.maxWidth, constraints.maxHeight);
            final Offset characterScreen = _worldToScreen(_currentCharacterWorld(), size);
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                CustomPaint(
                  painter: _ZigZagPainter(
                    pathTiles: _pathTiles,
                    currentIndex: _currentTileIndex,
                    progress: _segmentProgress,
                    movingAlongX: _movingAlongX,
                    worldToScreen: (Offset w) => _worldToScreen(w, size),
                    level: _currentLevel,
                    particles: _particles,
                    tileSize: _tileSizePx,
                  ),
                ),
                // Character sprite (child icon), rendered as a widget for crisp scaling
                Positioned(
                  left: characterScreen.dx - 14,
                  top: characterScreen.dy - 28,
                  child: Transform.rotate(
                    angle: _characterTilt,
                    child: Column(
                      children: [
                        Icon(Icons.child_care, color: Colors.pinkAccent.shade200, size: 28),
                        Container(
                          width: 22,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.black26,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        )
                      ],
                    ),
                  ),
                ),

                // HUD: score, level, best, pause
                Positioned(
                  top: 18,
                  left: 12,
                  right: 12,
                  child: Row(
                    children: [
                      _hudPill(icon: Icons.stacked_line_chart, label: 'Score', value: '$_score'),
                      const SizedBox(width: 8),
                      _hudPill(icon: Icons.emoji_events, label: 'Best', value: '$_bestScore'),
                      const Spacer(),
                      _hudPill(icon: Icons.map, label: 'Level', value: '${_levelIndex + 1}/${_levels.length}'),
                      const SizedBox(width: 8),
                      _roundIconButton(icon: _isPaused ? Icons.play_arrow : Icons.pause, onTap: _togglePause),
                    ],
                  ),
                ),

                if (_showLevelUp)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'Level ${_levelIndex + 1}: ${_currentLevel.name}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                if (_isPaused)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black38,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Paused',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            _primaryButton('Resume', _togglePause),
                            const SizedBox(height: 10),
                            _primaryButton('Restart', () => setState(_resetWorld)),
                            const SizedBox(height: 10),
                            _primaryButton('Exit', () => Navigator.of(context).pop()),
                          ],
                        ),
                      ),
                    ),
                  ),

                if (_isGameOver)
                  Positioned.fill(
                    child: Container(
                      color: Colors.black45,
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          const Text(
                            'Game Over',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Score: $_score   Best: $_bestScore',
                            style: const TextStyle(color: Colors.white70, fontSize: 18),
                          ),
                          const SizedBox(height: 24),
                          _primaryButton('Tap to Restart', () => setState(_resetWorld)),
                          const SizedBox(height: 10),
                          _primaryButton('Exit', () => Navigator.of(context).pop()),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _primaryButton(String title, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Text(
          title,
          style: const TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  Widget _roundIconButton({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.35),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: Colors.white),
      ),
    );
  }

  Widget _hudPill({required IconData icon, required String label, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.35),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            '$label: $value',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _ZigZagPainter extends CustomPainter {
  _ZigZagPainter({
    required this.pathTiles,
    required this.currentIndex,
    required this.progress,
    required this.movingAlongX,
    required this.worldToScreen,
    required this.level,
    required this.particles,
    required this.tileSize,
  });

  final List<math.Point<int>> pathTiles;
  final int currentIndex;
  final double progress;
  final bool movingAlongX;
  final Offset Function(Offset world) worldToScreen;
  final _Level level;
  final List<_Particle> particles;
  final double tileSize;

  @override
  void paint(Canvas canvas, Size size) {
    _paintBackground(canvas, size);

    final Paint tilePaint = Paint()..color = level.tileColor;
    final Paint tileEdgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = level.edgeColor.withOpacity(0.55);

    // Draw tiles around the current view
    final int start = math.max(0, currentIndex - 24);
    final int end = math.min(pathTiles.length - 1, currentIndex + 140);

    for (int i = start; i <= end; i++) {
      final Offset centerWorld = Offset(pathTiles[i].x + 0.5, pathTiles[i].y + 0.5);
      final Offset center = worldToScreen(centerWorld);
      _drawDiamondTile(canvas, center, tileSize, tilePaint, tileEdgePaint);
    }

    // Particles (in world coords)
    for (final _Particle p in particles) {
      final Offset s = worldToScreen(p.worldPos);
      final Paint pp = Paint()..color = p.color.withOpacity(math.max(0, p.life));
      canvas.drawCircle(s.translate(0, -6), 3.0, pp);
    }
  }

  void _paintBackground(Canvas canvas, Size size) {
    // Gradient background
    final Rect rect = Offset.zero & size;
    final Paint bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[level.bgTop, level.bgBottom],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Parallax diamonds
    final Paint cloudPaint = Paint()..color = Colors.white.withOpacity(0.1);
    final double w = size.width;
    final double h = size.height;

    for (int i = 0; i < 12; i++) {
      final double t = (i / 12.0);
      final double px = ((t * 3.0 + currentIndex * 0.01) % 1.0) * w;
      final double py = 40.0 + (i * 22.0) % (h * 0.8);
      final Path diamond = Path()
        ..moveTo(px, py - 10)
        ..lineTo(px + 16, py)
        ..lineTo(px, py + 10)
        ..lineTo(px - 16, py)
        ..close();
      canvas.drawPath(diamond, cloudPaint);
    }
  }

  void _drawDiamondTile(Canvas canvas, Offset center, double size, Paint fill, Paint edge) {
    final double w = size * 0.7;
    final double h = size * 0.35;

    final Path diamond = Path()
      ..moveTo(center.dx, center.dy - h)
      ..lineTo(center.dx + w, center.dy)
      ..lineTo(center.dx, center.dy + h)
      ..lineTo(center.dx - w, center.dy)
      ..close();

    // Simple height shading
    final Paint shade = Paint()..color = Colors.black.withOpacity(0.06);

    canvas.drawPath(diamond, fill);
    canvas.drawPath(diamond, edge);

    final Path bottom = Path()
      ..moveTo(center.dx, center.dy + h)
      ..lineTo(center.dx + w, center.dy)
      ..lineTo(center.dx, center.dy)
      ..close();
    canvas.drawPath(bottom, shade);
  }

  @override
  bool shouldRepaint(covariant _ZigZagPainter oldDelegate) {
    return oldDelegate.currentIndex != currentIndex ||
        oldDelegate.progress != progress ||
        oldDelegate.movingAlongX != movingAlongX ||
        oldDelegate.pathTiles != pathTiles ||
        oldDelegate.level != level ||
        oldDelegate.particles != particles;
  }
}

class _Particle {
  _Particle({
    required this.worldPos,
    required this.velocity,
    required this.life,
    required this.color,
  });
  Offset worldPos;
  Offset velocity;
  double life; // seconds remaining ~ used as opacity too
  Color color;
}

class _Level {
  const _Level({
    required this.name,
    required this.startSpeed,
    required this.maxSpeed,
    required this.acceleration,
    required this.tileColor,
    required this.edgeColor,
    required this.bgTop,
    required this.bgBottom,
  });

  final String name;
  final double startSpeed;
  final double maxSpeed;
  final double acceleration;
  final Color tileColor;
  final Color edgeColor;
  final Color bgTop;
  final Color bgBottom;
}