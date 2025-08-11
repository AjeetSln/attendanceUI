import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;

class ZigZagGameScreen extends StatefulWidget {
  const ZigZagGameScreen({super.key});

  @override
  State<ZigZagGameScreen> createState() => _ZigZagGameScreenState();
}

class _ZigZagGameScreenState extends State<ZigZagGameScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  late DateTime _lastTickTime;

  // Path represented as grid tiles, each tile is 1x1 in world units
  final List<math.Point<int>> _pathTiles = <math.Point<int>>[];

  // Index i means we are traveling from tile i -> i+1
  int _currentTileIndex = 0;

  // Progress along current segment [0..1)
  double _segmentProgress = 0.0;

  // Current movement axis: true => +x, false => +y
  bool _movingAlongX = true;

  // Player intent: whether the player tapped during the current segment to request a turn
  bool _pendingToggle = false;

  // Game state
  bool _isGameOver = false;
  int _score = 0;

  // Tuning
  static const double _tilesPerSecondStart = 2.4;
  static const double _tileSizePx = 48.0; // logical pixels for tile rendering
  static const int _initialAheadTiles = 200;

  double _currentSpeedTilesPerSecond = _tilesPerSecondStart;

  @override
  void initState() {
    super.initState();
    _resetGame();
    _ticker = createTicker(_onTick)..start();
    _lastTickTime = DateTime.now();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _resetGame() {
    _pathTiles
      ..clear()
      ..add(const math.Point<int>(0, 0));

    // Start by moving +x, then strictly alternate to form a zig-zag path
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
    _movingAlongX = true; // first segment is +x
    _pendingToggle = false;
    _isGameOver = false;
    _score = 0;
    _currentSpeedTilesPerSecond = _tilesPerSecondStart;
  }

  void _ensureAheadTiles(int minAhead) {
    // Ensure we always have at least minAhead tiles beyond current index
    while (_pathTiles.length - 1 - _currentTileIndex < minAhead) {
      final bool lastStepWasX =
          _pathTiles[_pathTiles.length - 1].x != _pathTiles[_pathTiles.length - 2].x;
      final math.Point<int> prev = _pathTiles.last;
      // Alternate axis to maintain zig-zag
      final math.Point<int> next = lastStepWasX
          ? math.Point<int>(prev.x, prev.y + 1)
          : math.Point<int>(prev.x + 1, prev.y);
      _pathTiles.add(next);
    }
  }

  void _onTick(Duration _) {
    if (_isGameOver) return;

    final DateTime now = DateTime.now();
    final double dt = now.difference(_lastTickTime).inMicroseconds / 1e6;
    _lastTickTime = now;

    // Gradually increase speed for difficulty
    _currentSpeedTilesPerSecond =
        math.min(7.0, _currentSpeedTilesPerSecond + dt * 0.05);

    _segmentProgress += _currentSpeedTilesPerSecond * dt;

    while (_segmentProgress >= 1.0 && !_isGameOver) {
      _segmentProgress -= 1.0;
      _arriveAtNextTile();
    }

    // Keep path extended
    _ensureAheadTiles(200);

    if (mounted) setState(() {});
  }

  void _arriveAtNextTile() {
    // We have reached the next tile center
    _currentTileIndex += 1;
    _score += 1;

    // Determine road's next segment axis requirement
    final math.Point<int> a = _pathTiles[_currentTileIndex];
    final math.Point<int> b = _pathTiles[_currentTileIndex + 1];
    final bool nextRoadAlongX = b.x != a.x; // true if x changes, else y changes

    final bool shouldTurn = _movingAlongX != nextRoadAlongX; // road changes axis?

    if (shouldTurn) {
      if (_pendingToggle) {
        _movingAlongX = !_movingAlongX; // perform the turn
      } else {
        _triggerGameOver();
        return;
      }
    } else {
      // No turn needed, proceed straight; ignore taps
    }

    // Consume the tap intent (one tap per segment)
    _pendingToggle = false;
  }

  void _triggerGameOver() {
    _isGameOver = true;
  }

  void _handleTap() {
    if (_isGameOver) {
      setState(_resetGame);
      return;
    }
    // Record player's intent to turn at the next tile boundary
    _pendingToggle = true;
  }

  // Utility: convert world grid center to isometric screen coordinates
  Offset _worldToScreen(Offset world, Size size) {
    // Isometric projection-like transform
    final double isoX = (world.dx - world.dy) * (_tileSizePx * 0.5);
    final double isoY = (world.dx + world.dy) * (_tileSizePx * 0.25);

    // Keep ball roughly at 40% height
    final Offset ballWorld = _currentBallWorldPosition();
    final double ballIsoX = (ballWorld.dx - ballWorld.dy) * (_tileSizePx * 0.5);
    final double ballIsoY = (ballWorld.dx + ballWorld.dy) * (_tileSizePx * 0.25);

    final double targetScreenX = size.width / 2;
    final double targetScreenY = size.height * 0.45;

    final double dx = isoX - ballIsoX + targetScreenX;
    final double dy = isoY - ballIsoY + targetScreenY;
    return Offset(dx, dy);
  }

  Offset _centerOfTile(math.Point<int> p) => Offset(p.x + 0.5, p.y + 0.5);

  Offset _currentBallWorldPosition() {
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final Size size = Size(constraints.maxWidth, constraints.maxHeight);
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
                ),
              ),
              Positioned(
                top: 24,
                left: 16,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(Icons.stacked_line_chart, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(
                          '$_score',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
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
                          'Score: $_score',
                          style: const TextStyle(color: Colors.white70, fontSize: 18),
                        ),
                        const SizedBox(height: 24),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          child: const Text(
                            'Tap to Restart',
                            style: TextStyle(
                              color: Colors.black87,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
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
  });

  final List<math.Point<int>> pathTiles;
  final int currentIndex;
  final double progress;
  final bool movingAlongX;
  final Offset Function(Offset world) worldToScreen;

  static const double tileSize = _ZigZagGameScreenState._tileSizePx;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint tilePaint = Paint()..color = const Color(0xFF455A64);
    final Paint tileEdgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0xFF263238).withOpacity(0.5);

    final Paint ballPaint = Paint()..color = const Color(0xFFEC407A);
    final Paint shadowPaint = Paint()..color = Colors.black26;

    // Draw a subset of tiles around the current index
    final int start = math.max(0, currentIndex - 20);
    final int end = math.min(pathTiles.length - 1, currentIndex + 120);

    for (int i = start; i <= end; i++) {
      final Offset centerWorld = Offset(pathTiles[i].x + 0.5, pathTiles[i].y + 0.5);
      final Offset center = worldToScreen(centerWorld);
      _drawDiamondTile(canvas, center, tileSize, tilePaint, tileEdgePaint);
    }

    // Draw the ball
    final math.Point<int> fromTile = pathTiles[currentIndex];
    final math.Point<int> toTile = pathTiles[currentIndex + 1];
    final Offset from = worldToScreen(Offset(fromTile.x + 0.5, fromTile.y + 0.5));
    final Offset to = worldToScreen(Offset(toTile.x + 0.5, toTile.y + 0.5));

    final Offset ballPos = Offset(
      from.dx + (to.dx - from.dx) * progress,
      from.dy + (to.dy - from.dy) * progress,
    );

    // Simple shadow
    canvas.drawCircle(ballPos.translate(0, 8), 9, shadowPaint);

    canvas.drawCircle(ballPos.translate(0, -6), 10, ballPaint);
  }

  void _drawDiamondTile(Canvas canvas, Offset center, double size, Paint fill, Paint edge) {
    final double w = size * 0.7; // width of diamond
    final double h = size * 0.35; // height of diamond

    final Path diamond = Path()
      ..moveTo(center.dx, center.dy - h)
      ..lineTo(center.dx + w, center.dy)
      ..lineTo(center.dx, center.dy + h)
      ..lineTo(center.dx - w, center.dy)
      ..close();

    canvas.drawPath(diamond, fill);
    canvas.drawPath(diamond, edge);
  }

  @override
  bool shouldRepaint(covariant _ZigZagPainter oldDelegate) {
    return oldDelegate.currentIndex != currentIndex ||
        oldDelegate.progress != progress ||
        oldDelegate.movingAlongX != movingAlongX ||
        oldDelegate.pathTiles != pathTiles;
  }
}