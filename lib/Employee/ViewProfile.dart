import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class Viewprofile extends StatefulWidget {
  final String employeeId; // Pass the employee ID as an argument

  const Viewprofile({super.key, required this.employeeId});

  @override
  _ViewprofileState createState() => _ViewprofileState();
}

class _ViewprofileState extends State<Viewprofile> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  late Future<Map<String, dynamic>> employeeData;

  @override
  void initState() {
    super.initState();
    // Fetch employee data when the widget is initialized
    employeeData = fetchEmployee();
  }

  Future<Map<String, dynamic>> fetchEmployee() async {
    final token = await _storage.read(key: 'auth_token');
    if (token == null) {
      throw Exception('Authentication token not found');
    }

    final url = Uri.parse('https://advancetechsolution.co/api2/auth/profile'); // Replace with your actual endpoint

    try {
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        return json.decode(response.body); // Return the profile data
      } else {
        throw Exception('Failed to load profile data');
      }
    } catch (error) {
      throw Exception('Error fetching profile data: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AppBar(
              title: const Text('View Profile'),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const Divider(height: 1, color: Colors.grey), // Divider after AppBar
          ],
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: employeeData,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data == null) {
            return const Center(child: Text('No profile data found'));
          }

          final data = snapshot.data!;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Profile Picture
                CircleAvatar(
                  radius: screenWidth * 0.12, // Adjust size based on screen width
                  backgroundImage: data['profilePic'] != null && data['profilePic'] != ''
                      ? NetworkImage(data['profilePic'])
                      : null,
                  child: data['profilePic'] == null || data['profilePic'] == ''
                      ? const Icon(Icons.person, size: 50)
                      : null,
                ),
                const SizedBox(height: 16),

                // Name, Employee ID, Category
                Text(
                  data['name'] ?? 'Unknown Name',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Emp ID: ${data['employeeId'] ?? 'N/A'}',
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),
                Text(
                  'Category: ${data['category'] ?? 'N/A'}',
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),
                const Divider(height: 20, thickness: 1, color: Colors.grey), // Divider below Category
                const SizedBox(height: 20),

                // Email
                _buildInfoRow(Icons.email, data['email'] ?? 'No Email Provided'),

                // Mobile
                _buildInfoRow(Icons.phone, data['mobile'] ?? 'No Mobile Number'),

                // Address
                _buildInfoRow(Icons.location_on, data['address'] ?? 'No Address'),

                // Weekoff Schedule (Handle List)
                _buildLabeledListSection(
                  'Your Weekoff Day',
                  Icons.calendar_today,
                  data['weekoffSchedule'],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // Add a labeled section for the weekoff schedule
  Widget _buildLabeledListSection(String label, IconData icon, dynamic listData) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          _buildListInfoRow(icon, listData),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  // New Function to Handle List Data
  Widget _buildListInfoRow(IconData icon, dynamic listData) {
    if (listData == null || listData.isEmpty) {
      return _buildInfoRow(icon, 'No Data Available');
    }

    // Join the list into a single string
    if (listData is List) {
      String joinedList = listData.join(', '); // Convert list to a comma-separated string
      return _buildInfoRow(icon, joinedList);
    }

    // Handle unexpected types gracefully
    return _buildInfoRow(icon, 'Invalid Data Format');
  }
}
