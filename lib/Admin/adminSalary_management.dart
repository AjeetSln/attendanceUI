import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart'; // For date parsing
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SalaryManagementScreen extends StatefulWidget {
  final Map<String, dynamic> employee;
  final DateTime selectedEndDate;

  const SalaryManagementScreen({
    super.key,
    required this.employee,
    required this.selectedEndDate,
  });

  @override
  _SalaryManagementScreenState createState() => _SalaryManagementScreenState();
}

class _SalaryManagementScreenState extends State<SalaryManagementScreen> {
  bool isLoading = true;
  Map<String, dynamic>? attendanceRecord;
  String? errorMessage;
  double? netSalary;
  final storage = FlutterSecureStorage();
  Future<String?> getAuthToken() async {
  return await storage.read(key: 'auth_token'); // Token को key से retrieve करें
}

   @override
  void initState() {
    super.initState();
    calculateSalary();
  }
Future<void> calculateSalary() async {
  setState(() {
    isLoading = true;
    errorMessage = null;
  });

  try {
    final employeeId = widget.employee['employeeId'];
    final DateTime endDate = widget.selectedEndDate;
    final previousMonthDate = DateTime(endDate.year, endDate.month - 1, 1);
    final int daysInPreviousMonth = DateTime(endDate.year, endDate.month, 0).day;
    final DateTime startDate = endDate.subtract(Duration(days: daysInPreviousMonth)); // 30 days before selected end date

    // Fetch attendance records for the last month
    final attendanceResponse = await http.get(
      Uri.parse(
          'https://advancetechsolution.co/api2/salary/attendance?employeeId=$employeeId'),
    );

    if (attendanceResponse.statusCode == 404 || attendanceResponse.body.isEmpty) {
      setState(() {
        isLoading = false;
        errorMessage = 'No attendance record found for this employee';
      });
      return;
    }

    if (attendanceResponse.statusCode != 200) {
      throw Exception('Failed to fetch attendance');
    }

    final List<dynamic> attendanceData = json.decode(attendanceResponse.body);

    // Parse hh:mm:ss to Duration with error handling
    Duration parseTimeString(String? timeString) {
      if (timeString == null || timeString.isEmpty) return Duration.zero;
      try {
        final parts = timeString.split(':');
        final int hours = int.parse(parts[0]);
        final int minutes = int.parse(parts[1]);
        final int seconds = int.parse(parts[2]);
        return Duration(hours: hours, minutes: minutes, seconds: seconds);
      } catch (e) {
        return Duration.zero; // Fallback for invalid data
      }
    }

    // Filter attendance records within the selected month range
    final List<Map<String, dynamic>> filteredAttendance = attendanceData
        .where((record) {
          final String? dateString = record['date'];
          if (dateString == null) return false;

          try {
            final DateTime attendanceDate = DateFormat("EEE MMM dd yyyy").parse(dateString);
            return attendanceDate.isAfter(startDate) && attendanceDate.isBefore(endDate.add(const Duration(days: 1)));
          } catch (e) {
            return false;
          }
        })
        .map((record) => {
              'hoursWorked': parseTimeString(record['hoursWorked']),
              'overtimeHours': parseTimeString(record['overtimeHours']),
              'underTimeHours': parseTimeString(record['underTimeHours']),
            })
        .toList();

    if (filteredAttendance.isEmpty) {
      setState(() {
        isLoading = false;
        errorMessage = 'No attendance record found for this employee';
      });
      return;
    }

    // Calculate total hours worked, overtime, and undertime
    Duration totalHoursWorked = Duration.zero;
    Duration totalOvertimeHours = Duration.zero;
    Duration totalUndertimeHours = Duration.zero;

    for (var record in filteredAttendance) {
      totalHoursWorked += record['hoursWorked'];
      totalOvertimeHours += record['overtimeHours'];
      totalUndertimeHours += record['underTimeHours'];
    }
     final String? token = await getAuthToken();
    if (token == null) {
      setState(() {
        isLoading = false;
        errorMessage = 'Authentication token missing';
      });
      return;
    }

    // Fetch employee details
    final employeeResponse = await http.get(
      Uri.parse(
          'https://advancetechsolution.co/api2/admin/employees?endDate=${endDate.toIso8601String()}'),
      headers: {
        'Authorization': 'Bearer $token', // Token को Header में जोड़े
        'Content-Type': 'application/json',
      },
    );

    if (employeeResponse.statusCode != 200 || employeeResponse.body.isEmpty) {
      throw Exception('Failed to fetch employee details');
    }

    final List<dynamic> employeeDetails = json.decode(employeeResponse.body);
    if (employeeDetails.isEmpty) {
      throw Exception('No employee details found');
    }

    final employeeDetail = employeeDetails.firstWhere(
      (employee) => employee['employeeId'] == employeeId,
      orElse: () => null,
    );

    if (employeeDetail == null) {
      throw Exception('Employee details not found');
    }

    final double monthlySalary = double.parse(
      employeeDetail['salary'].toString(),
    );

    // Correct salary calculation logic
    final double hourlySalary = monthlySalary; // Assuming 160 working hours per month
    final double totalWorkedHours = totalHoursWorked.inSeconds / 3600;  // Convert seconds to hours

// Gross salary = Total worked hours * hourly salary
    final double grossSalary = totalWorkedHours * hourlySalary;

    // Deductions
    final double employerPf = grossSalary * 0.125;
    final double employeePf = grossSalary * 0.12;
    final double employerEsic = grossSalary * 0.0325;
    final double employeeEsic = grossSalary * 0.0075;

    final double totalDeductions = employeePf + employeeEsic;
    final double calculatedNetSalary = grossSalary - totalDeductions;
    final double totalPf = employerPf + employeePf;
    final double totalEsic = employeeEsic + employerEsic;

    setState(() {
      isLoading = false;
      attendanceRecord = {
        'hoursWorked': totalHoursWorked,
        'underTimeHours': totalUndertimeHours,
        'grossSalary': grossSalary,
        'netSalary': calculatedNetSalary,
        'totalPf': totalPf,
        'totalEsic': totalEsic,
      };
      netSalary = calculatedNetSalary;
    });
  } catch (e) {
    setState(() {
      isLoading = false;
      errorMessage = 'Error occurred: $e';
    });
  }
}

  @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('Salary Details'),
    ),
    body: Padding(
      padding: const EdgeInsets.all(16.0),
      child: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.red),
                  ),
                )
              : attendanceRecord != null
                  ? Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Center(
                              child: Text(
                                'Salary Details',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Employee: ${widget.employee['name']}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Total Hours Worked'),
                                Text(
                                  attendanceRecord!['hoursWorked']
                                      .toString()
                                      .split('.')
                                      .first,
                                ),
                              ],
                            ),
                          
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Gross Salary',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  '₹${attendanceRecord!['grossSalary'].toStringAsFixed(2)}',
                                  style: const TextStyle(color: Colors.green),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Total PF Payable'),
                                Text(
                                  '₹${attendanceRecord!['totalPf'].toStringAsFixed(2)}',
                                ),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Total ESIC Payable'),
                                Text(
                                  '₹${attendanceRecord!['totalEsic'].toStringAsFixed(2)}',
                                ),
                              ],
                            ),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Net Salary',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  '₹${attendanceRecord!['netSalary'].toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                  : const Center(child: Text('No salary data available')),
    ),
  );
}
}


// EmployeeSalaryPage: Select date and view employee salaries
class AdminEmployeeSalaryPage extends StatefulWidget {
  const AdminEmployeeSalaryPage({super.key});

  @override
  _EmployeeSalaryPageState createState() => _EmployeeSalaryPageState();
}

class _EmployeeSalaryPageState extends State<AdminEmployeeSalaryPage> {
  DateTime? selectedDate;
  List<Map<String, dynamic>> employees = [];
  bool isLoading = false;
  String? errorMessage;
  final storage = FlutterSecureStorage();
  Future<String?> getAuthToken() async {
  return await storage.read(key: 'auth_token'); // Token को key से retrieve करें
}


  // Fetch employees whose salary period ends on the selected date
  Future<void> fetchEmployees(DateTime date) async {
  setState(() {
    isLoading = true;
    errorMessage = null;
  });

  try {
    // Token को retrieve करें
    final String? token = await getAuthToken();
    if (token == null) {
      setState(() {
        isLoading = false;
        errorMessage = 'Authentication token missing';
      });
      return;
    }

    // API कॉल करें और token को header में भेजें
    final response = await http.get(
      Uri.parse(
          'https://advancetechsolution.co/api2/admin/employees?endDate=${date.toIso8601String()}'),
      headers: {
        'Authorization': 'Bearer $token', // Token को Header में जोड़े
        'Content-Type': 'application/json',
      },
    );

    if (response.statusCode == 200) {
      final List<dynamic> employeeList = json.decode(response.body);
      setState(() {
        employees =
            employeeList.map((e) => e as Map<String, dynamic>).toList();
        isLoading = false;
      });
    } else if (response.statusCode == 404) {
      setState(() {
        employees = [];
        isLoading = false;
        errorMessage = 'No employees found for the selected date';
      });
    } else {
      throw Exception('Failed to fetch employees');
    }
  } catch (e) {
    setState(() {
      isLoading = false;
      errorMessage = 'An error occurred: $e';
    });
  }
}

  // Show Date Picker to select the end date
  void _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null && picked != selectedDate) {
      setState(() {
        selectedDate = picked;
      });
      fetchEmployees(picked); // Fetch employees on the selected date
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Employee Salary')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ElevatedButton(
              onPressed: () => _selectDate(context),
              child: const Text('Select End Date'),
            ),
            if (selectedDate != null) ...[
              const SizedBox(height: 20),
              Text(
                'Selected Date: ${selectedDate!.toLocal()}'.split(' ')[0],
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
            const SizedBox(height: 20),
            if (isLoading)
              const Center(child: CircularProgressIndicator())
            else if (errorMessage != null)
              Center(
                  child: Text(errorMessage!,
                      style: const TextStyle(color: Colors.red)))
            else if (employees.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: employees.length,
                  itemBuilder: (context, index) {
                    final employee = employees[index];
                    final profilePic = employee['profilePic'] ?? '';
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: profilePic.isNotEmpty
                              ? NetworkImage(profilePic)
                              : null,
                          child: profilePic.isEmpty
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        title: Text(employee['name']),
                        subtitle:
                            Text('Employee ID: ${employee['employeeId']}'),
                        trailing: ElevatedButton(
                          onPressed: () {
                            if (selectedDate == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content:
                                        Text('Please select a date first')),
                              );
                              return;
                            }

                            final String? creationDateString =
                                employee['createdAt'];
                            if (creationDateString == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Creation date is missing for this employee'),
                                ),
                              );
                              return;
                            }

                            final DateTime creationDate =
                                DateTime.parse(creationDateString);
                            final DateTime selectedEndDate = selectedDate!;
                            DateTime currentCycleEndDate = DateTime(
                              selectedEndDate.year,
                              selectedEndDate.month,
                              creationDate.day,
                            );

                            if (selectedEndDate.day < creationDate.day) {
                              currentCycleEndDate = DateTime(
                                selectedEndDate.year,
                                selectedEndDate.month - 1,
                                creationDate.day,
                              );
                            }

                            // Navigate to SalaryManagementScreen
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => SalaryManagementScreen(
                                  employee: employee,
                                  selectedEndDate: currentCycleEndDate,
                                ),
                              ),
                            );
                          },
                          child: const Text('View Salary'),
                        ),
                      ),
                    );
                  },
                ),
              )
            else
              const Center(
                  child: Text('No employees found for the selected date')),
          ],
        ),
      ),
    );
  }
}
