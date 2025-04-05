import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminAllotOfficeScreen extends StatefulWidget {
  const AdminAllotOfficeScreen({super.key});

  @override
  _AllotOfficeScreenState createState() => _AllotOfficeScreenState();
}

class _AllotOfficeScreenState extends State<AdminAllotOfficeScreen> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  List<dynamic> employees = [];
  List<dynamic> offices = [];
  Map<String, String> selectedOffices = {}; // Maps employeeId to selected officeId

  @override
  void initState() {
    super.initState();
    fetchEmployees();
    fetchOffices();
  }

  // Fetch all employee data
  Future<void> fetchEmployees() async {
    final token = await _storage.read(key: 'auth_token');
    final response = await http.get(
      Uri.parse('https://advancetechsolution.co/api2/auth/employees'),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );
    if (response.statusCode == 200) {
      setState(() {
        employees = json.decode(response.body);
      });
    } else {
      print('Failed to load employees');
    }
  }

  // Fetch office data
  Future<void> fetchOffices() async {
  try {
    // Get the auth token from secure storage
    final token = await _storage.read(key: 'auth_token');

    if (token == null) {
      print('No auth token found');
      return;
    }

    // Fetch the office locations from the server with the auth token in headers
    final response = await http.get(
      Uri.parse('https://advancetechsolution.co/api2/officeLocations'),
      headers: {
        'Authorization': 'Bearer $token', // Send the auth token in the header
      },
    );

    if (response.statusCode == 200) {
      // Successfully fetched office locations
      setState(() {
        offices = json.decode(response.body); // Store the office locations
      });
    } else {
      print('Failed to load offices: ${response.statusCode}');
    }
  } catch (error) {
    print('Error fetching office locations: $error');
  }
}

  // Function to allot office
  Future<void> allotOffice(String employeeId, String officeId) async {
    final office = offices.firstWhere((o) => o['_id'] == officeId);
    final officeName = office['name'] ?? 'Unnamed Office'; // Handle null officeName

    print('Allotting office for Employee ID: $employeeId to Office ID: $officeId ($officeName)'); // Log the request

    final response = await http.post(
      Uri.parse('https://advancetechsolution.co/api2/assign-office'),
      headers: <String, String>{
        'Content-Type': 'application/json; charset=UTF-8',
      },
      body: jsonEncode({
        'employeeId': employeeId,
        'officeId': officeId,
        'officeName': officeName, // Include officeName in the request body
      }),
    );

    print('Response Status: ${response.statusCode}');
    print('Response Body: ${response.body}'); // Log the response

    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Office "$officeName" allotted successfully')),
      );

      // Update the selected office for the employee without refetching the employee list
      setState(() {
        selectedOffices[employeeId] = officeId;
      });
      selectedOffices.remove(employeeId);
    } else {
      final errorMessage = jsonDecode(response.body)['message'];
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to allot office "$officeName": $errorMessage')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Allot Office'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(8.0),
        child: Column(
          children: [
            const Text(
              'Allot Office',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            employees.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: employees.length,
                    itemBuilder: (context, index) {
                      final employee = employees[index];

                      final employeeName =
                          employee['name'] ?? 'Unknown'; // Fallback name
                      final employeeId =
                          employee['employeeId'] ?? 'N/A'; // Fallback ID

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundImage: employee['profilePic'] !=
                                            null
                                        ? NetworkImage(employee['profilePic'])
                                        : null,
                                    child: employee['profilePic'] == null
                                        ? Text(employeeName[0]) // Initial
                                        : null,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child:
                                        Text('$employeeName (ID: $employeeId)'),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  const Text('Office: '),
                                  DropdownButton<String>(
                                    value: selectedOffices[
                                            employee['employeeId']], // Fallback to null
                                    hint: const Text('Select Office'),
                                    items: offices.map((office) {
                                      return DropdownMenuItem<String>(
                                        value: office['_id'].toString(),
                                        child: Text(office['name'] ?? 'Unnamed Office'),
                                      );
                                    }).toList(),
                                    onChanged: (newOffice) {
                                      setState(() {
                                        selectedOffices[
                                                employee['employeeId']] =
                                            newOffice!;
                                      });
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: () {
                                  if (selectedOffices[employee['employeeId']] !=
                                      null) {
                                    final officeId = selectedOffices[employee['employeeId']]!;
                                    allotOffice(employee['employeeId'], officeId);
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text('Please select an office')),
                                    );
                                  }
                                },
                                child: const Text('Allot Office'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
