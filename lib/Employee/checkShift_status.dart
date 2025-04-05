import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

class ShiftAssignmentsScreen extends StatefulWidget {
  final String loggedInEmployeeId;

  const ShiftAssignmentsScreen({super.key, required this.loggedInEmployeeId});

  @override
  _ShiftAssignmentsScreenState createState() => _ShiftAssignmentsScreenState();
}

class _ShiftAssignmentsScreenState extends State<ShiftAssignmentsScreen> {
  List<dynamic> assignments = [];
  List<dynamic> shifts = [];
  String? selectedShiftId;
  String? shiftStart;
  String? shiftEnd;

  @override
  void initState() {
    super.initState();
    fetchAssignments();
    fetchShifts();
  }

  // Fetch shift assignments from the backend
  Future<void> fetchAssignments() async {
    final response = await http.get(
      Uri.parse('https://advancetechsolution.co/api2/Shift/shift-assignments'),
    );

    if (response.statusCode == 200) {
      setState(() {
        assignments = sortAssignments(filterAssignments(json.decode(response.body)));
      });
    } else {
      print('Failed to load shift assignments');
    }
  }

  // Fetch all shifts from the backend for the dropdown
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

  // Filter assignments based on the logged-in employee ID
  List<dynamic> filterAssignments(List<dynamic> allAssignments) {
    final currentDate = DateTime.now();
    final List<dynamic> employeeAssignments = allAssignments.where((assignment) {
      final employeeId = assignment['employeeId'];
      return employeeId == widget.loggedInEmployeeId;
    }).toList();

    // Add flag to highlight the current assignment
    for (var assignment in employeeAssignments) {
      final fromDate = DateTime.tryParse(assignment['fromDate'] ?? '');
      final toDate = DateTime.tryParse(assignment['toDate'] ?? '');

      assignment['isCurrent'] = fromDate != null &&
          toDate != null &&
          currentDate.isAfter(fromDate) &&
          currentDate.isBefore(toDate);
    }

    return employeeAssignments;
  }

  // Sort assignments to prioritize new assignments, then current, then others
  List<dynamic> sortAssignments(List<dynamic> assignments) {
    final currentDate = DateTime.now();

    // Categorize assignments
    final newAssignments = assignments.where((a) {
      final fromDate = DateTime.tryParse(a['fromDate'] ?? '');
      return fromDate != null && fromDate.isAfter(currentDate);
    }).toList();

    final currentAssignments = assignments.where((a) => a['isCurrent'] == true).toList();
    final otherAssignments = assignments.where((a) {
      final fromDate = DateTime.tryParse(a['fromDate'] ?? '');
      return fromDate != null && fromDate.isBefore(currentDate) && a['isCurrent'] != true;
    }).toList();

    // Combine sorted assignments
    return [...newAssignments, ...currentAssignments, ...otherAssignments];
  }

  String formatDate(String date) {
    try {
      final parsedDate = DateTime.parse(date);
      return DateFormat('dd/MM/yyyy').format(parsedDate);
    } catch (e) {
      return 'N/A';
    }
  }

  // Display shift start and end time for the selected shift
  void displayShiftTime() {
    final selectedShift = shifts.firstWhere(
      (shift) => shift['_id'] == selectedShiftId,
      orElse: () => null,
    );

    if (selectedShift != null) {
      setState(() {
        shiftStart = selectedShift['shiftStart'];
        shiftEnd = selectedShift['shiftEnd'];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shift Assignments'),
      ),
      body: Column(
        children: [
          // Shift Assignments Table
          Expanded(
            child: assignments.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Employee')),
                        DataColumn(label: Text('From Date')),
                        DataColumn(label: Text('To Date')),
                        DataColumn(label: Text('Shift Name')),
                      ],
                      rows: assignments.map((assignment) {
                        final employeeId = assignment['employeeId'] ?? 'Unknown';
                        final shiftName = assignment['shiftName'] ?? 'No shift';
                        final fromDate = formatDate(assignment['fromDate'] ?? '');
                        final toDate = formatDate(assignment['toDate'] ?? '');
                        final isCurrent = assignment['isCurrent'] == true;
                        final isNew = DateTime.tryParse(assignment['fromDate'] ?? '')?.isAfter(DateTime.now()) ?? false;

                        return DataRow(
                          cells: [
                            DataCell(Text(
                              employeeId,
                              style: TextStyle(
                                fontWeight: isCurrent || isNew ? FontWeight.bold : FontWeight.normal,
                                color: isCurrent
                                    ? Colors.blue
                                    : (isNew ? const Color.fromARGB(255, 16, 17, 16) : Colors.black),
                              ),
                            )),
                            DataCell(Text(fromDate)),
                            DataCell(Text(toDate)),
                            DataCell(Text(shiftName)),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
          ),
          const SizedBox(height: 20),
          const Text(
            "Check Your Shift Time",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          // Dropdown and Check Time Section
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                // Shift Name Dropdown
                DropdownButton<String>(
                  value: selectedShiftId,
                  hint: const Text('Select Shift Name'),
                  onChanged: (String? newValue) {
                    setState(() {
                      selectedShiftId = newValue;
                      shiftStart = null;
                      shiftEnd = null;
                    });
                  },
                  items: shifts.map<DropdownMenuItem<String>>((shift) {
                    return DropdownMenuItem<String>(
                      value: shift['_id'],
                      child: Text(shift['shiftName']),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                // Check Time Button
                ElevatedButton(
                  onPressed: displayShiftTime,
                  child: const Text('Check Time'),
                ),
                const SizedBox(height: 10),
                // Display Shift Time
                if (shiftStart != null && shiftEnd != null)
                  Text('Shift Time: $shiftStart - $shiftEnd'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
