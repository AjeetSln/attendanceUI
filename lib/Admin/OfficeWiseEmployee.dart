import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class OfficeWiseEmployeeScreen extends StatefulWidget {
  const OfficeWiseEmployeeScreen({super.key});

  @override
  _OfficeWiseEmployeeScreenState createState() =>
      _OfficeWiseEmployeeScreenState();
}

class _OfficeWiseEmployeeScreenState extends State<OfficeWiseEmployeeScreen> {
  List<dynamic> offices = [];
  String? selectedOfficeId;
  List<dynamic> employees = [];
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    fetchOffices();
  }

  // Fetch office data from the backend
  Future<void> fetchOffices() async {
    setState(() {
      isLoading = true;
    });
    try {
      final response = await http.get(
        Uri.parse('https://advancetechsolution.co/api2/officeLocations'),
      );
      if (response.statusCode == 200) {
        setState(() {
          offices = json.decode(response.body);
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
        print('Failed to load offices: ${response.statusCode}');
      }
    } catch (error) {
      setState(() {
        isLoading = false;
      });
      print('Error fetching offices: $error');
    }
  }

  // Fetch employees for the selected office
  Future<void> fetchEmployees(String officeId) async {
    setState(() {
      isLoading = true;
    });
    try {
      final response = await http.get(
        Uri.parse('https://advancetechsolution.co/api2/employees/office/$officeId'),
      );
      if (response.statusCode == 200) {
        setState(() {
          employees = json.decode(response.body);
          isLoading = false;
        });
      } else {
        setState(() {
          isLoading = false;
        });
        print('Failed to load employees: ${response.statusCode}');
      }
    } catch (error) {
      setState(() {
        isLoading = false;
      });
      print('Error fetching employees: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Office-Wise Employees')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Office', // Add this text
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            isLoading
                ? const Center(child: CircularProgressIndicator())
                : DropdownButton<String>(
                    hint: const Text('Select Office'),
                    value: selectedOfficeId,
                    onChanged: (String? newValue) {
                      setState(() {
                        selectedOfficeId = newValue;
                      });
                      if (newValue != null) {
                        fetchEmployees(newValue); // Fetch employees for the selected office
                      }
                    },
                    items: offices.map<DropdownMenuItem<String>>((office) {
                      return DropdownMenuItem<String>(
                        value: office['_id'].toString(), // Use '_id' as value
                        child: Text(office['name'] ?? 'Unnamed Office'), // Display 'name'
                      );
                    }).toList(),
                  ),
            const SizedBox(height: 20),
            if (employees.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: employees.length,
                  itemBuilder: (context, index) {
                    return Card(
                      elevation: 5,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: CircleAvatar(
                          radius: 30,
                          backgroundImage: NetworkImage(
                            employees[index]['profilePic'] ??
                                'https://www.example.com/default-profile-pic.jpg', // Replace with default image if null
                          ),
                        ),
                        title: Text(
                          employees[index]['name'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        subtitle: Text(
                          'Employee ID: ${employees[index]['employeeId']}',
                          style: const TextStyle(
                              fontSize: 14, color: Colors.grey),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
