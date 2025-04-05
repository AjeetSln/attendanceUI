import 'package:flutter/material.dart';
import 'AllotShiftScreen.dart';
import 'CreateShiftScreen.dart';
import 'ViewManageShiftsScreen.dart'; // Import the new screen file

class ShiftManagement extends StatelessWidget {
  const ShiftManagement({super.key});

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 107, 246, 100),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Image.asset(
              'assets/images/logo2.png',
              height: screenHeight * 0.04,
            ),
            const SizedBox(width: 8),
            Text(
              'Advancetech Solutions',
              style: TextStyle(
                fontSize: screenWidth * 0.04,
                fontWeight: FontWeight.bold,
                color: const Color.fromARGB(255, 24, 107, 233),
              ),
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.settings, // Icon before "Manage Shift"
                  size: 32,
                  color: Colors.black,
                ),
                const SizedBox(width: 8),
                Text(
                  "Manage Shift",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: screenWidth * 0.06,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 40),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CreateShiftScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(
                  vertical: screenHeight * 0.05,
                  horizontal: screenWidth * 0.35, // Adjust padding for button size
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: TextStyle(
                  fontSize: screenWidth * 0.030,
                  fontWeight: FontWeight.bold,
                ),
              ),
              icon: const Icon(Icons.add, size: 24), // Add icon before text
              label: const Text('Create Shift'),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AllotShiftScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(
                  vertical: screenHeight * 0.05,
                  horizontal: screenWidth * 0.37, // Adjust padding for button size
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: TextStyle(
                  fontSize: screenWidth * 0.030,
                  fontWeight: FontWeight.bold,
                ),
              ),
              icon: const Icon(Icons.assignment, size: 24), // Add icon before text
              label: const Text('Allot Shift'),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ViewManageShiftsScreen()),
                );
              },
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.symmetric(
                  vertical: screenHeight * 0.05,
                  horizontal: screenWidth * 0.27, // Adjust padding for button size
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: TextStyle(
                  fontSize: screenWidth * 0.030,
                  fontWeight: FontWeight.bold,
                ),
              ),
              icon: const Icon(Icons.view_list, size: 24), // Add icon before text
              label: const Text('View & Manage Shifts'),
            ),
          ],
        ),
      ),
    );
  }
}
