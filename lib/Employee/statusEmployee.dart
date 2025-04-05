import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

class Statusemployee extends StatefulWidget {
  const Statusemployee({super.key});

  @override
  State<Statusemployee> createState() => _StatusemployeeState();
}

class _StatusemployeeState extends State<Statusemployee> {
  final storage = const FlutterSecureStorage();
  List<dynamic> attendanceData = [];
  List<dynamic> last7DaysData = [];
  bool isLoading = true;

  Future<void> fetchAttendanceData() async {
    final token = await storage.read(key: 'auth_token');
    if (token == null) {
      print("Token not found");
      setState(() {
        isLoading = false;
      });
      return;
    }

    final url = Uri.parse('https://advancetechsolution.co/api2/weekly-attendance');

    try {
      final response = await http.get(url, headers: {
        'Authorization': 'Bearer $token',
      });

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        // Define a custom date format to match the API response
        final DateFormat inputFormat = DateFormat('EEE MMM dd yyyy');

        // Filter the last 7 days
        final now = DateTime.now();
        final sevenDaysAgo = now.subtract(const Duration(days: 45));

        final filteredData = data.where((record) {
          try {
            // Parse the date using the custom format
            final recordDate = inputFormat.parse(record['date']);
            return recordDate.isAfter(sevenDaysAgo) &&
                recordDate.isBefore(now.add(const Duration(days: 1)));
          } catch (e) {
            print("Error parsing date: ${record['date']} - $e");
            return false;
          }
        }).toList();

        // Sort the filtered data in descending order by date
        final Map<String, List<dynamic>> groupedData = {};
        for (var record in filteredData) {
          final date = record['date'];
          if (groupedData[date] == null) {
            groupedData[date] = [];
          }
          groupedData[date]!.add(record);
        }

        // Sort records within each date and sort dates descending
        final List<Map<String, dynamic>> sortedData = [];
        groupedData.forEach((date, records) {
          records.sort((a, b) {
            final timeA = DateTime.parse(
                a['checkOutTime'] ?? a['checkInTime'] ?? now.toString());
            final timeB = DateTime.parse(
                b['checkOutTime'] ?? b['checkInTime'] ?? now.toString());
            return timeB.compareTo(timeA); // Latest times first
          });
          sortedData.add({'date': date, 'records': records});
        });

        sortedData.sort((a, b) {
          final dateA = inputFormat.parse(a['date']);
          final dateB = inputFormat.parse(b['date']);
          return dateB.compareTo(dateA); // Descending order by date
        });

        setState(() {
          attendanceData = data;
          last7DaysData = sortedData;
          isLoading = false;
        });
      } else {
        throw Exception('Failed to load attendance data');
      }
    } catch (e) {
      print("Error fetching data: $e");
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    fetchAttendanceData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Status'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Employee Info
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Name : ${attendanceData.isNotEmpty ? attendanceData[0]['name'] : ''}',
                            style: const TextStyle(
                                fontSize: 18,
                                color: Colors.blue,
                                fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Emp ID : ${attendanceData.isNotEmpty ? attendanceData[0]['employeeId'] : ''}',
                            style: const TextStyle(
                                fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),

                  // Weekly Record Title with Icon
                  const Row(
                    children: [
                      Icon(Icons.calendar_today, size: 24, color: Colors.blue),
                      SizedBox(width: 8),
                      Text(
                        'Your Record',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4), // Add spacing before the line
                  const Divider(
                    color: Colors.grey, // Line color
                    thickness: 1, // Line thickness
                  ),
                  const SizedBox(height: 30),

                  // Table Headers
                  Container(
                    color: Colors.grey.shade200,
                    padding:
                        const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Date',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Attendance Data
                  Expanded(
                    child: ListView.builder(
                      itemCount: last7DaysData.length,
                      itemBuilder: (context, index) {
                        final dayData = last7DaysData[index];
                        final date = dayData['date'];
                        final records = dayData['records'];

                        // Create a widget for each record under the date
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Display the date
                            Container(
                              color: Colors.blue.shade100,
                            child:Padding(
                              
                              padding: const EdgeInsets.all(8.0),
                              child: Text(
                                date ?? '',
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ),
                            ),
                            // List of records for the date
                            ...records.map<Widget>((record) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 10, horizontal: 8),
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom:
                                        BorderSide(color: Colors.grey.shade300),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    // Check-In Column
                                    Expanded(
                                      child: Column(
                                        children: [
                                          const Text(
                                            'Check-In',
                                            style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.blue),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            record['checkInTime'] != null
                                                ? DateFormat('HH:mm:ss').format(
                                                    DateTime.parse(record[
                                                            'checkInTime'])
                                                        .toLocal())
                                                : 'N/A',
                                            style:
                                                const TextStyle(fontSize: 14),
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Check-Out Column
                                    Expanded(
                                      child: Column(
                                        children: [
                                          const Text(
                                            'Check-Out',
                                            style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.green),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            record['checkOutTime'] != null
                                                ? DateFormat('HH:mm:ss').format(
                                                    DateTime.parse(record[
                                                            'checkOutTime'])
                                                        .toLocal())
                                                : 'N/A',
                                            style:
                                                const TextStyle(fontSize: 14),
                                            textAlign: TextAlign.center,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          ],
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
