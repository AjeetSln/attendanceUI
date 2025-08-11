import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({super.key});

  @override
  _LoadingScreenState createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  bool _showName = true;  // Initially show the name
  bool _moveLogo = false;  // Initially the logo is on the left side

  @override
  void initState() {
    super.initState();
    _checkTokenAndNavigate();
    _animateLogoAndName();
  }

  void _checkTokenAndNavigate() async {
  final token = await _storage.read(key: 'auth_token');
  final role = await _storage.read(key: 'user_role'); // Read the user role

  if (token != null && role != null) {
    // Delay before navigating to the appropriate dashboard
    Future.delayed(const Duration(seconds: 3), () {
      if (role == 'admin') {
        Navigator.pushReplacementNamed(context, '/adminDashboard');
      } else if (role == 'employee') {
        Navigator.pushReplacementNamed(context, '/employeeDashboard');
      } else if (role == 'super-admin') {
        Navigator.pushReplacementNamed(context, '/superAdminDashboard');
      } else {
        Navigator.pushReplacementNamed(context, '/login'); // Fallback to login
      }
    });
  } else {
    // Delay before navigating to the login screen
    Future.delayed(const Duration(seconds: 3), () {
      Navigator.pushReplacementNamed(context, '/login');
    });
  }
}


  void _animateLogoAndName() {
    // First animate the logo to the center and hide the name
    Future.delayed(const Duration(seconds: 1), () {
      setState(() {
        _moveLogo = true; // Move the logo to center
        _showName = false; // Hide the name
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Background color
      body: Stack(
        children: [
          // Logo animation (moving to the center)
          AnimatedPositioned(
            left: _moveLogo ? MediaQuery.of(context).size.width / 2 - 60 : 20,
            top: MediaQuery.of(context).size.height / 2 - 60,
            duration: const Duration(seconds: 1),
            curve: Curves.easeInOut,
            child: AnimatedOpacity(
              opacity: 1.0, // Always visible
              duration: const Duration(seconds: 1),
              child: GestureDetector(
                onLongPress: () {
                  Navigator.pushNamed(context, '/zigzag');
                },
                child: SizedBox(
                  height: 120,
                  width: 120,
                  child: Image.asset(
                    'assets/images/logo2.png',
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
          
          // Name fading out
          AnimatedOpacity(
            opacity: _showName ? 1.0 : 0.0,
            duration: const Duration(seconds: 1),
            child: const Center(
              child: Text(
                'Advancetech Solution',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  color: Colors.blue,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
