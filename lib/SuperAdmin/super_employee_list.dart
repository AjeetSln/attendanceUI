import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'superEditemployee.dart'; // Import the edit screen

class SuperEmployeeListScreen extends StatefulWidget {
  const SuperEmployeeListScreen({super.key});

  @override
  State<SuperEmployeeListScreen> createState() => _SEmployeeListScreenState();
}

class _SEmployeeListScreenState extends State<SuperEmployeeListScreen> {
  final _storage = const FlutterSecureStorage(); // Secure storage for the token
  List<dynamic> employees = []; // List to hold employee data
  bool isLoading = true; // Loading state for the UI

  @override
  void initState() {
    super.initState();
    fetchEmployees(); // Fetch employees on screen initialization
  }

  // Fetch employee data from backend
  Future<void> fetchEmployees() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null || token.isEmpty) {
        throw Exception("Token is null or empty");
      }

      final response = await http.get(
        Uri.parse('https://advancetechsolution.co/api2/auth/Semployees'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      // Log response for debugging
      print('Response Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        setState(() {
          employees = json.decode(response.body);
          isLoading = false; // Data loaded
        });
      } else {
        setState(() {
          isLoading = false; // Stop loading even on error
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load employees. Status code: ${response.statusCode}')),
        );
      }
    } catch (e) {
      setState(() {
        isLoading = false; // Stop loading in case of an exception
      });
      print('Error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  // Navigate to Edit Employee screen
  void navigateToEditScreen(dynamic employee) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SuperEditEmployeeScreen(employee: employee),
      ),
    );

    // Refresh the list if an update was made
    if (result == true) {
      fetchEmployees();
    }
  }

  // Delete employee from backend
  void deleteEmployee(String employeeId) async {
    try {
      final token = await _storage.read(key: 'auth_token');
      final response = await http.delete(
        Uri.parse('https://advancetechsolution.co/api2/auth/employees/$employeeId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      // Log the response for debugging purposes
      print('Delete Response: ${response.body}');
      print('Status Code: ${response.statusCode}');

      if (response.statusCode == 200) {
        setState(() {
          employees.removeWhere((emp) => emp['employeeId'] == employeeId);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Employee deleted successfully')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to delete employee')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Employee List'),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(), // Show a loader while fetching data
            )
          : employees.isEmpty
              ? const Center(
                  child: Text('No employees found'),
                )
              : ListView.builder(
                  itemCount: employees.length,
                  itemBuilder: (context, index) {
                    final employee = employees[index];

                    // Safely retrieve fields from the employee object with null checks
                    final profilePic = employee['profilePic'] ?? ''; 
                    final name = employee['name'] ?? 'Unknown';
                    final employeeId = employee['employeeId'] ?? 'N/A';

                    return Card(
                      elevation: 3,
                      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: profilePic.isNotEmpty
                              ? NetworkImage(profilePic)
                              : null,
                          child: profilePic.isEmpty ? const Icon(Icons.person) : null,
                        ),
                        title: Text(name),
                        subtitle: Text('ID: $employeeId'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () {
                                navigateToEditScreen(employee);
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () {
                                deleteEmployee(employeeId);
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
