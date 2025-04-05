import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class WeekoffManagementScreen extends StatefulWidget {
  const WeekoffManagementScreen({super.key});

  @override
  _WeekoffManagementScreenState createState() =>
      _WeekoffManagementScreenState();
}

class _WeekoffManagementScreenState extends State<WeekoffManagementScreen> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  late Future<List<Employee>> _employees;
  List<Employee> _filteredEmployees = [];
  String _searchQuery = "";

  @override
  void initState() {
    super.initState();
    _employees = fetchEmployeeData();
  }

  // Fetch employee data from the backend
  Future<List<Employee>> fetchEmployeeData() async {
    final token = await _storage.read(key: 'auth_token');
    const String apiUrl = 'https://advancetechsolution.co/api2/auth/employees';

    final response = await http.get(
      Uri.parse(apiUrl),
      headers: {
        'Authorization': 'Bearer $token',
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      final employees = data.map((json) => Employee.fromJson(json)).toList();
      _filteredEmployees = employees; // Initialize filtered list
      return employees;
    } else {
      throw Exception('Failed to load employee data');
    }
  }

  // Filter employees based on search query
  void _filterEmployees(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
      _filteredEmployees = _filteredEmployees.where((employee) {
        final nameMatch = employee.name.toLowerCase().contains(_searchQuery);
        final idMatch = employee.employeeId.toLowerCase().contains(_searchQuery);
        final categoryMatch =
            employee.category.toLowerCase().contains(_searchQuery);
        return nameMatch || idMatch || categoryMatch;
      }).toList();
    });
  }

  // Update weekoff schedule for an employee
  Future<void> updateWeekoffSchedule(
      String employeeId, List<String> weekoffDays) async {
    final token = await _storage.read(key: 'auth_token');
    final String apiUrl =
        'https://advancetechsolution.co/api2/update-weekoff/$employeeId';

    try {
      final response = await http.put(
        Uri.parse(apiUrl),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'weekoffDays': weekoffDays,
        }),
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Weekoff schedule updated successfully')),
        );
        setState(() {
          _employees = fetchEmployeeData(); // Refresh the list after updating
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text('Failed to update weekoff schedule: ${response.body}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  // Show a dialog for updating weekoff schedule
  void showUpdateWeekoffDialog(BuildContext context, Employee employee) {
    List<String> selectedWeekoffDays = employee.weekoffSchedule;
    final List<String> weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Update Weekoff for ${employee.name}'),
          content: StatefulBuilder(
            builder: (BuildContext context, StateSetter setState) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: weekdays.map((day) {
                  return CheckboxListTile(
                    title: Text(day),
                    value: selectedWeekoffDays.contains(day),
                    onChanged: (bool? isChecked) {
                      setState(() {
                        if (isChecked == true) {
                          selectedWeekoffDays.add(day);
                        } else {
                          selectedWeekoffDays.remove(day);
                        }
                      });
                    },
                  );
                }).toList(),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                updateWeekoffSchedule(employee.employeeId, selectedWeekoffDays);
                Navigator.pop(context);
              },
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Weekoff Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {
              showSearchDialog(context);
            },
          ),
        ],
      ),
      body: FutureBuilder<List<Employee>>(
        future: _employees,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No employee data found'));
          }

          return ListView.builder(
            itemCount: _filteredEmployees.length,
            itemBuilder: (context, index) {
              final employee = _filteredEmployees[index];
              return Card(
                margin: const EdgeInsets.all(8.0),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage: employee.profilePic != null
                        ? NetworkImage(employee.profilePic!)
                        : null,
                    child: employee.profilePic == null
                        ? const Icon(Icons.person)
                        : null,
                  ),
                  title: Text(employee.name),
                  subtitle: Text(
                    'Employee ID: ${employee.employeeId}\nCategory: ${employee.category}\nWeekoff Schedule: ${employee.weekoffSchedule.join(', ')}',
                  ),
                  trailing: ElevatedButton(
                    onPressed: () {
                      showUpdateWeekoffDialog(context, employee);
                    },
                    child: const Text('Update Weekoff'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // Helper function to show search dialog
  void showSearchDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Filter Employees'),
          content: TextField(
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Search by name, ID, or category'),
            onChanged: (value) {
              _filterEmployees(value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}

// Employee model
class Employee {
  final String employeeId;
  final String name;
  final String category;
  final String? profilePic;
  final List<String> weekoffSchedule;

  Employee({
    required this.employeeId,
    required this.name,
    required this.category,
    this.profilePic,
    required this.weekoffSchedule,
  });

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      employeeId: json['employeeId'] ?? '',
      name: json['name'] ?? '',
      category: json['category'] ?? '',
      profilePic: json['profilePic'],
      weekoffSchedule: List<String>.from(json['weekoffSchedule'] ?? []),
    );
  }
}
