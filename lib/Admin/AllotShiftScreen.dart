import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AllotShiftScreen extends StatefulWidget {
  const AllotShiftScreen({super.key});

  @override
  _AllotShiftScreenState createState() => _AllotShiftScreenState();
}

class _AllotShiftScreenState extends State<AllotShiftScreen> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  List<dynamic> employees = [];
  List<dynamic> shifts = [];
  Map<String, List<Map<String, String>>> employeeShifts = {};

  @override
  void initState() {
    super.initState();
    fetchEmployees();
    fetchShifts();
  }

  Future<void> fetchEmployees() async {
    final token = await _storage.read(key: 'auth_token');
    final response = await http.get(
      Uri.parse('https://advancetechsolution.co/api2/auth/employees'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      setState(() {
        employees = json.decode(response.body);
      });
    } else {
      print('Failed to load employees');
    }
  }

  Future<void> fetchShifts() async {
    final response = await http.get(
      Uri.parse('https://advancetechsolution.co/api2/Shift/all-shifts'),
    );

    if (response.statusCode == 200) {
      setState(() {
        shifts = json.decode(response.body);
      });
    } else {
      print('Failed to load shifts');
    }
  }

  Future<void> allotShift(String employeeId) async {
  if (employeeShifts[employeeId] == null || employeeShifts[employeeId]!.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please assign at least one shift')),
    );
    return;
  }

  final shiftAssignments = employeeShifts[employeeId]!;
  bool allShiftsAssigned = true;

  for (var assignment in shiftAssignments) {
    final response = await http.post(
      Uri.parse('https://advancetechsolution.co/api2/Shift/assign-shift'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({
        'employeeId': employeeId,
        'shiftId': assignment['shiftId'],
        'shiftName': assignment['shiftName'],
        'shiftStart': assignment['shiftStart'],
        'shiftEnd': assignment['shiftEnd'],
        'fromDate': assignment['fromDate'],
        'toDate': assignment['toDate'],
      }),
    );

    if (response.statusCode != 201) {
      final errorMessage = jsonDecode(response.body)['message'];
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to assign shift: $errorMessage')),
      );
      allShiftsAssigned = false;
      print('Failed to assign shift: $errorMessage');
    }
  }

  if (allShiftsAssigned) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All shifts assigned successfully')),
    );

    // Reset employeeShifts for the given employeeId and update the UI
    setState(() {
      employeeShifts[employeeId] = [];
    });
  }
}

  void addShiftForEmployee(String employeeId) {
    setState(() {
      if (employeeShifts[employeeId] == null) {
        employeeShifts[employeeId] = [];
      }
      employeeShifts[employeeId]!.add({
        'shiftId': '',
        'fromDate': '',
        'toDate': '',
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Allot Multiple Shifts')),
      body: SingleChildScrollView(
        child: Column(
          children: employees.map((employee) {
            final employeeId = employee['employeeId'];
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${employee['name']} (ID: $employeeId)'),
                    ListView.builder(
                      shrinkWrap: true,
                      itemCount: employeeShifts[employeeId]?.length ?? 0,
                      itemBuilder: (context, index) {
                        final assignment = employeeShifts[employeeId]![index];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Wrap Row inside SingleChildScrollView to make it scrollable horizontally
                                SingleChildScrollView(
                                  scrollDirection: Axis.horizontal, // Allow horizontal scrolling
                                  child: Row(
                                    children: [
                                      // Shift Dropdown
                                      SizedBox(
                                        width: 200, // Constrain width of dropdown
                                        child: DropdownButton<String>(
                                          value: assignment['shiftId']!.isNotEmpty
                                              ? assignment['shiftId']
                                              : null,
                                          hint: const Text('Select Shift'),
                                          items: shifts.map((shift) {
                                            return DropdownMenuItem<String>(
                                              value: shift['_id'],
                                              child: Text(shift['shiftName']),
                                            );
                                          }).toList(),
                                          onChanged: (value) {
                                            setState(() {
                                              assignment['shiftId'] = value!;
                                              final selectedShift = shifts.firstWhere(
                                                  (shift) => shift['_id'] == value);
                                              assignment['shiftName'] = selectedShift['shiftName'];
                                              assignment['shiftStart'] = selectedShift['shiftStart'];
                                              assignment['shiftEnd'] = selectedShift['shiftEnd'];
                                            });
                                          },
                                        ),
                                      ),
                                      // From Date Picker
                                      SizedBox(
                                        width: 150, // Constrain width of date pickers
                                        child: TextField(
                                          decoration:
                                              const InputDecoration(labelText: 'From Date'),
                                          readOnly: true,
                                          onTap: () async {
                                            final pickedDate = await showDatePicker(
                                              context: context,
                                              initialDate: DateTime.now(),
                                              firstDate: DateTime(2023),
                                              lastDate: DateTime(2101),
                                            );
                                            if (pickedDate != null) {
                                              setState(() {
                                                assignment['fromDate'] =
                                                    pickedDate.toIso8601String().split('T')[0];
                                              });
                                            }
                                          },
                                          controller: TextEditingController(
                                              text: assignment['fromDate']),
                                        ),
                                      ),
                                      // To Date Picker
                                      SizedBox(
                                        width: 150, // Constrain width of date pickers
                                        child: TextField(
                                          decoration:
                                              const InputDecoration(labelText: 'To Date'),
                                          readOnly: true,
                                          onTap: () async {
                                            final pickedDate = await showDatePicker(
                                              context: context,
                                              initialDate: DateTime.now(),
                                              firstDate: DateTime(2023),
                                              lastDate: DateTime(2101),
                                            );
                                            if (pickedDate != null) {
                                              setState(() {
                                                assignment['toDate'] =
                                                    pickedDate.toIso8601String().split('T')[0];
                                              });
                                            }
                                          },
                                          controller: TextEditingController(
                                              text: assignment['toDate']),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    ElevatedButton(
                      onPressed: () => addShiftForEmployee(employeeId),
                      child: const Text('Add Shift'),
                    ),
                    ElevatedButton(
                      onPressed: () => allotShift(employeeId),
                      child: const Text('Allot Shifts'),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
