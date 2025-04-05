import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/intl.dart';

class MonthlyStatus extends StatefulWidget {
  const MonthlyStatus({super.key});

  @override
  State<MonthlyStatus> createState() => _MonthlyStatusState();
}

class _MonthlyStatusState extends State<MonthlyStatus> {
  final storage = const FlutterSecureStorage();
  String? selectedMonth;
  List<Map<String, dynamic>> attendanceData = [];
  bool isLoading = false;

  // Get current and previous month dynamically
  List<String> getAllowedMonths() {
    DateTime now = DateTime.now();
    DateTime prevMonth = DateTime(now.year, now.month - 1, 1);
    String currentMonth = DateFormat('yyyy-MM').format(now);
    String previousMonth = DateFormat('yyyy-MM').format(prevMonth);
    return [previousMonth, currentMonth];
  }

  // Generate all dates for the selected month
  List<String> getAllDatesInMonth(String month) {
    DateTime startDate = DateFormat('yyyy-MM').parse(month);
    DateTime endDate = DateTime(
        startDate.year, startDate.month + 1, 0); // Last day of the month
    List<String> dates = [];
    for (int i = 0; i < endDate.day; i++) {
      DateTime date = startDate.add(Duration(days: i));
      dates.add(DateFormat('EEE, MMM dd, yyyy').format(date));
    }
    return dates;
  }

  // Parse hh:mm:ss and return total seconds
  int parseTimeToSeconds(String time) {
    List<String> parts = time.split(':');
    if (parts.length != 3) return 0;
    int hours = int.tryParse(parts[0]) ?? 0;
    int minutes = int.tryParse(parts[1]) ?? 0;
    int seconds = int.tryParse(parts[2]) ?? 0;
    return hours * 3600 + minutes * 60 + seconds;
  }

  // Convert total seconds to hh:mm:ss format
  String formatSecondsToTime(int totalSeconds) {
    int hours = totalSeconds ~/ 3600;
    int minutes = (totalSeconds % 3600) ~/ 60;
    int seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> fetchAttendance(String month) async {
    setState(() {
      isLoading = true;
    });

    final token = await storage.read(key: 'auth_token');
    if (token == null) {
      print("Token not found");
      setState(() {
        isLoading = false;
      });
      return;
    }

    final url = Uri.parse(
        'https://advancetechsolution.co/api2/monthly-attendance?month=$month');
    try {
      final response = await http.get(url, headers: {
        'Authorization': 'Bearer $token',
      }).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);

        Map<String, int> dailySecondsWorked = {};

        for (var record in data) {
          DateTime parsedDate = DateTime.parse(record['date']).toLocal();
          String formattedDate =
              DateFormat('EEE, MMM dd, yyyy').format(parsedDate);

          String hoursWorked = record['hoursWorked'] ?? '00:00:00';
          int secondsWorked = parseTimeToSeconds(hoursWorked);

          if (dailySecondsWorked.containsKey(formattedDate)) {
            dailySecondsWorked[formattedDate] =
                dailySecondsWorked[formattedDate]! + secondsWorked;
          } else {
            dailySecondsWorked[formattedDate] = secondsWorked;
          }
        }

        List<String> allDates = getAllDatesInMonth(month);
        if (mounted) {
          setState(() {
            attendanceData = allDates.map((date) {
              return {
                'date': date,
                'hoursWorked': dailySecondsWorked[date] != null
                    ? formatSecondsToTime(dailySecondsWorked[date]!)
                    : '00:00:00',
              };
            }).toList();
          });
        }
      } else if (response.statusCode == 404) {
        if (mounted) {
          setState(() {
            attendanceData = [];
          });
        }
        print("No attendance data for the selected month.");
      } else {
        throw Exception('Failed to load data');
      }
    } catch (error) {
      print('Error details: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error fetching data')),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    List<String> allowedMonths = getAllowedMonths();

    // Calculate total hours worked in seconds
    int totalSecondsWorked = attendanceData.fold<int>(
        0,
        (sum, record) =>
            sum + parseTimeToSeconds(record['hoursWorked'] ?? '00:00:00'));

    String totalHoursWorked = formatSecondsToTime(totalSecondsWorked);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Attendance'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.calendar_month, size: 24, color: Colors.blue),
                  SizedBox(width: 8),
                  Text(
                    'Monthly Attendance',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  const Text(
                    'Select Month:',
                    style: TextStyle(fontSize: 16),
                  ),
                  const SizedBox(width: 10),
                  DropdownButton<String>(
                    value: selectedMonth,
                    hint: const Text('Select Month'),
                    items: allowedMonths.map((String month) {
                      return DropdownMenuItem<String>(
                        value: month,
                        child: Text(month),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedMonth = value;
                        attendanceData = [];
                      });
                      if (value != null) {
                        fetchAttendance(value);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (isLoading)
                const Center(child: CircularProgressIndicator())
              else if (attendanceData.isNotEmpty)
                Table(
                  border: TableBorder.all(color: Colors.black, width: 1),
                  children: [
                    TableRow(
                      decoration: BoxDecoration(color: Colors.grey.shade300),
                      children: const [
                        Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Text(
                            'Date',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Text(
                            'Hours Worked',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                    ...attendanceData.map((record) {
                      return TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              record['date'],
                              textAlign: TextAlign.center,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8.0),
                            child: Text(
                              record['hoursWorked'],
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      );
                    }),
                    TableRow(
                      decoration: BoxDecoration(color: Colors.grey.shade200),
                      children: [
                        const Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Text(
                            'Total Hours Worked',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            totalHoursWorked,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              else
                const Center(child: Text('No attendance data found.')),
            ],
          ),
        ),
      ),
    );
  }
}
