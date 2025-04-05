import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../Admin/OfficeWiseEmployee.dart';
import 'SuperAdminAddemployee.dart';
import 'attendance_report_screen.dart';
import 'all_generate_reports_screen.dart';
import 'salary_management_screen.dart';

import 'super_employee_list.dart';

class SuperAdminDashboard extends StatelessWidget {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  const SuperAdminDashboard({super.key});

  Future<void> _logout(BuildContext context) async {
    // Clear the auth token from secure storage
    await _storage.delete(key: 'auth_token');
    await _storage.delete(key: 'user_role'); // Also clear the role if necessary

    // Navigate back to the login screen
    Navigator.pushReplacementNamed(context, '/login');
  }

  @override
  Widget build(BuildContext context) {
    // Get screen width and height for responsiveness
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.blue.shade50,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Image.asset(
              'assets/images/logo2.png',
              height: screenHeight * 0.04, // Adjust logo size based on screen height
            ),
            const SizedBox(width: 8),
            Text(
              'Advancetech Solutions',
              style: TextStyle(
                fontSize: screenWidth * 0.04, // Adjust font size based on screen width
                fontWeight: FontWeight.bold,
                color: const Color.fromARGB(255, 24, 107, 233),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context), // Logout functionality
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: screenWidth * 0.04, // Proportional padding based on screen width
          vertical: screenHeight * 0.02,  // Proportional padding based on screen height
        ),
        child: Column(
          mainAxisSize: MainAxisSize.max,
          children: [
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.admin_panel_settings,
                  size: 50,
                  color: Color.fromARGB(255, 24, 107, 233),
                ), // Icon before Admin Panel text
                SizedBox(width: 8),
                Text(
                  'Super Admin Panel',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    color: Color.fromARGB(255, 24, 107, 233),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(
                  child: DashboardButton(
                    icon: Icons.people,
                    label: 'Admin&Employee List',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const SuperEmployeeListScreen()),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: DashboardButton(
                    icon: Icons.how_to_reg,
                    label: 'Add Admin&Employee',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const SuperManageEmployeeScreen()),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),
            // Wrap the dashboard tiles in SingleChildScrollView for vertical scrolling
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    DashboardTile(
                      label: 'Attendance Report',
                      icon: Icons.assessment, // Icon for Attendance Report
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AttendanceReportScreen()),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    DashboardTile(
                      label: 'All Generate Reports',
                      icon: Icons.description, // Icon for All Generate Reports
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AllGenerateReportsScreen()),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    DashboardTile(
                      label: 'Salary Management',
                      icon: Icons.monetization_on, // Icon for Salary Management
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const EmployeeSalaryPage()),
                        );
                      },
                    ),
                   
                    const SizedBox(height: 10),
                    DashboardTile(
                      label: 'OfficeWiseEmployee',
                      icon: Icons.work, // Icon for Shift Management
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const OfficeWiseEmployeeScreen()),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      backgroundColor: Colors.blue.shade50,
    );
  }
}

class DashboardButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const DashboardButton({super.key, required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.2, // Adjust container height proportionally
        decoration: BoxDecoration(
          color: Colors.purple.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: Colors.black87),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
            ),
          ],
        ),
      ),
    );
  }
}

class DashboardTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const DashboardTile({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        tileColor: Colors.purple.shade100,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        leading: Icon(icon, size: 30, color: Colors.black54), // Add the icon here
        title: Text(
          label,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, color: Colors.black54),
        onTap: onTap,
      ),
    );
  }
}
