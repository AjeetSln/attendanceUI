import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_xlsio/xlsio.dart' as xls;
import 'package:open_file/open_file.dart';

class AdminAllGenerateReportsScreen extends StatefulWidget {
  const AdminAllGenerateReportsScreen({super.key});

  @override
  State<AdminAllGenerateReportsScreen> createState() => _AllGenerateReportsScreenState();
}

class _AllGenerateReportsScreenState extends State<AdminAllGenerateReportsScreen> {
  bool isLoading = false;

  final String apiUrl = "https://advancetechsolution.co/api2/admin/attendance/all-reports";
   final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<void> fetchAndGenerateAllReports() async {
    setState(() {
      isLoading = true;
    });

    try {
      final token = await _storage.read(key: 'auth_token');
      final response = await http.get(Uri.parse(apiUrl),
      headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },);

      if (response.statusCode == 200) {
        List<dynamic> attendanceData = json.decode(response.body);

        if (attendanceData.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No attendance records found')),
            );
          }
          return;
        }

        final workbook = xls.Workbook();
        final sheet = workbook.worksheets[0];

        // Define headers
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

        // Set headers in the first row
       for (int i = 0; i < headers.length; i++) {
          var headerCell = sheet.getRangeByIndex(1, i + 1);
          headerCell.setText(headers[i]); // Set header text
          headerCell.cellStyle.bold = true; // Make header bold
          headerCell.cellStyle.hAlign = xls.HAlignType.center; // Center align header text
          headerCell.cellStyle.vAlign = xls.VAlignType.center; // Vertically center align header text
          sheet.getRangeByIndex(1, i + 1).columnWidth = 20; // Set column width for better visibility
        }

        // Populate data in the sheet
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

          sheet.getRangeByIndex(i + 2, 1).setText(row['employeeId']);
          sheet.getRangeByIndex(i + 2, 2).setText(row['name']);
          sheet.getRangeByIndex(i + 2, 3).setText(row['date']);
          sheet.getRangeByIndex(i + 2, 4).setText(formattedCheckInTime);
          sheet.getRangeByIndex(i + 2, 5).setText(formattedCheckOutTime);
          sheet.getRangeByIndex(i + 2, 6).setText(hoursWorked);
          sheet.getRangeByIndex(i + 2, 7).setText(overtimeHours);
          sheet.getRangeByIndex(i + 2, 8).setText(undertimeHours);
          sheet.getRangeByIndex(i + 2, 9).setText(row['shiftName'] ?? 'N/A');
        }

        // Save the workbook to a file
        final List<int> bytesList = workbook.saveAsStream();
        final Uint8List bytes = Uint8List.fromList(bytesList);
        workbook.dispose();

        await saveReport(bytes);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No record found')),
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

  Future<void> saveReport(Uint8List bytes) async {
    final directory = await getApplicationDocumentsDirectory();
    final filePath = "${directory.path}/All_Attendance_Report.xlsx";
    final file = File(filePath);
    await file.writeAsBytes(bytes, flush: true);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Download successful!')),
    );

    await OpenFile.open(filePath);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('All Generate Reports')),
      body: Center(
        child: ElevatedButton(
          onPressed: fetchAndGenerateAllReports,
          child: isLoading
              ? const CircularProgressIndicator()
              : const Text('Generate and Download Report'),
        ),
      ),
    );
  }
}
