import 'package:flutter/material.dart';
import 'Admin/AdminDashboard.dart';
import 'SuperAdmin/SuperAdmin.dart';
import 'Employee/EmployeeDashboard.dart';
import 'loading_screen.dart';
import 'login_screen.dart';
import 'game/zigzag_game.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Login Example',
      initialRoute: '/',
      routes: {
       '/': (context) => const LoadingScreen(),
        '/login': (context) => const LoginScreen(),
        '/adminDashboard': (context) => const AdminDashboard(),
        '/employeeDashboard': (context) =>  const EmployeeDashboard(),
        '/superAdminDashboard': (context) => const SuperAdminDashboard(),
        '/zigzag': (context) => const ZigZagGameScreen(),
      },
    );
  }
}
