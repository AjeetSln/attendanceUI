import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xls;
import 'package:open_file/open_file.dart'; // Use this package for opening files

class AssignEmpAttendanceReportScreen extends StatefulWidget {
  const AssignEmpAttendanceReportScreen({super.key});

  @override
  State<AssignEmpAttendanceReportScreen> createState() =>
      _AttendanceReportScreenState();
}

class _AttendanceReportScreenState
    extends State<AssignEmpAttendanceReportScreen> {
  DateTime? selectedDate;
  bool isLoading = false;

  final String apiUrl =
      "https://advancetechsolution.co/api2/admin/attendance/report";
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
  }

  Future<void> fetchAndGenerateReport() async {
    if (selectedDate == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a date')),
        );
      }
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      String formattedDate =
          DateFormat('EEE MMM dd yyyy').format(selectedDate!);
      final token = await _storage.read(key: 'auth_token');
      final response = await http.get(
        Uri.parse('$apiUrl?date=$formattedDate'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );
      if (response.statusCode == 200) {
        List<dynamic> attendanceData = json.decode(response.body);

        if (attendanceData.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No record found for this date')),
            );
          }
          return;
        }

        final workbook = xls.Workbook();
        final sheet = workbook.worksheets[0];

        final headers = [
          "Employee ID",
          "Name",
          "Date",
          "Check-In Time",
          "Check-Out Time",
          "Hours Worked",
          "Overtime Hours",
          "Undertime Hours",
          "Shift Name",
        ];

        // Add headers in the first row
        for (int i = 0; i < headers.length; i++) {
          var headerCell = sheet.getRangeByIndex(1, i + 1);
          headerCell.setText(headers[i]); // Set header text
          headerCell.cellStyle.bold = true; // Make header bold
          headerCell.cellStyle.hAlign = xls.HAlignType.center; // Center align header text
          headerCell.cellStyle.vAlign = xls.VAlignType.center; // Vertically center align header text
          sheet.getRangeByIndex(1, i + 1).columnWidth = 20; // Set column width for better visibility
        }

        // Add data rows
        for (int i = 0; i < attendanceData.length; i++) {
          final row = attendanceData[i];

          String? formattedCheckInTime = row['checkInTime'] != null
              ? DateFormat('HH:mm:ss')
                  .format(DateTime.parse(row['checkInTime']).toLocal())
              : 'N/A';
          String? formattedCheckOutTime = row['checkOutTime'] != null
              ? DateFormat('HH:mm:ss')
                  .format(DateTime.parse(row['checkOutTime']).toLocal())
              : 'N/A';

          String hoursWorked = row['hoursWorked'] ?? 'N/A';
          String overtimeHours = row['overtimeHours'] ?? '0';
          String undertimeHours = row['underTimeHours'] ?? '0';

          String hoursWorkedFormatted =
              hoursWorked != 'N/A' ? hoursWorked : '00:00:00';

          sheet.getRangeByIndex(i + 2, 1).setText(row['employeeId']);
          sheet.getRangeByIndex(i + 2, 2).setText(row['name']);
          sheet.getRangeByIndex(i + 2, 3).setText(row['date']);
          sheet.getRangeByIndex(i + 2, 4).setText(formattedCheckInTime);
          sheet.getRangeByIndex(i + 2, 5).setText(formattedCheckOutTime);
          sheet.getRangeByIndex(i + 2, 6).setText(hoursWorkedFormatted);
          sheet.getRangeByIndex(i + 2, 7).setText(overtimeHours);
          sheet.getRangeByIndex(i + 2, 8).setText(undertimeHours);
          sheet.getRangeByIndex(i + 2, 9).setText(row['shiftName'] ?? 'N/A');
        }

        final List<int> bytesList = workbook.saveAsStream();
        final Uint8List bytes = Uint8List.fromList(bytesList);
        workbook.dispose();

        await saveReport(bytes, formattedDate);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No record found for this date')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> saveReport(Uint8List bytes, String formattedDate) async {
    // Get the app's document directory
    final directory = await getApplicationDocumentsDirectory();
    final filePath =
        "${directory.path}/Attendance_Report_${formattedDate.replaceAll(' ', '_')}.xlsx";
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);

    // Show "Download Successful" snack bar without showing the directory path
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Download successful!')),
    );

    // Optionally open the file after download
    await OpenFile.open(filePath);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Report')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Date picker
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  selectedDate != null
                      ? "Selected Date: ${DateFormat('dd-MM-yyyy').format(selectedDate!)}"
                      : "Select a Date",
                  style: const TextStyle(fontSize: 16),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        selectedDate = pickedDate;
                      });
                    }
                  },
                  child: const Text('Pick Date'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Fetch and generate report button
            ElevatedButton(
              onPressed: fetchAndGenerateReport,
              child: isLoading
                  ? const CircularProgressIndicator()
                  : const Text('Generate and Download Report'),
            ),
          ],
        ),
      ),
    );
  }
}
