import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LeaveAccountScreen extends StatefulWidget {
  const LeaveAccountScreen({super.key});

  @override
  _LeaveAccountScreenState createState() => _LeaveAccountScreenState();
}

class _LeaveAccountScreenState extends State<LeaveAccountScreen> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  Map<String, int> leaveBalance = {}; // Stores leave balance by month
  Map<String, int> appliedLeave = {}; // Stores applied leave by month
  int totalLeave = 0;  // Stores total leave
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchLeaveData();
  }

  // Function to fetch leave balance and applied leave from backend
  Future<void> fetchLeaveData() async {
    try {
      final token = await _storage.read(key: 'auth_token');
      if (token == null) {
        throw Exception('Authentication token not found');
      }

      // Fetch leave balance
      const leaveBalanceUrl = 'https://4.186.9.84/api2/leave/leave-balance';
      final leaveBalanceResponse = await http.get(
        Uri.parse(leaveBalanceUrl),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (leaveBalanceResponse.statusCode == 200) {
        final responseData = json.decode(leaveBalanceResponse.body);
        setState(() {
          leaveBalance = Map<String, int>.from(responseData['leaveBalance']);
          totalLeave = responseData['totalLeave'];  // Store total leave
        });
      } else {
        throw Exception('Failed to fetch leave balance: ${leaveBalanceResponse.statusCode}');
      }

      // Fetch applied leave
      const appliedLeaveUrl = 'https://4.186.9.84/api2/leave/applied-leave';
      final appliedLeaveResponse = await http.get(
        Uri.parse(appliedLeaveUrl),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (appliedLeaveResponse.statusCode == 200) {
        final appliedLeaveData = json.decode(appliedLeaveResponse.body);
        setState(() {
          appliedLeave = Map<String, int>.from(appliedLeaveData);
          isLoading = false;
        });
      } else {
        throw Exception('Failed to fetch applied leave: ${appliedLeaveResponse.statusCode}');
      }
    } catch (e) {
      // Show error as a SnackBar
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
      setState(() {
        isLoading = false;
      });
    }
  }

  // Calculate the balance leave by subtracting applied leave from balance leave
  Map<String, int> calculateBalanceLeave() {
    Map<String, int> balanceLeave = {};
    leaveBalance.forEach((month, balance) {
      int applied = appliedLeave[month] ?? 0;
      balanceLeave[month] = balance - applied; // Calculate balance
    });
    return balanceLeave;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leave Account')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Row for Balance Leave and Applied Leave
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCard(
                        title: "Balance Leave",
                        content: leaveBalance.isNotEmpty
                            ? leaveBalance.entries
                                .map((e) => '${e.key}: ${e.value} days')
                                .join('\n')
                            : 'No data available',
                      ),
                      _buildCard(
                        title: "Applied Leave",
                        content: appliedLeave.isNotEmpty
                            ? appliedLeave.entries
                                .map((e) => '${e.key}: ${e.value} days')
                                .join('\n')
                            : 'No data available',
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Displaying calculated balance leave
                  _buildCard(
                    title: "Balance Leave (After Application)",
                    content: calculateBalanceLeave().entries
                        .map((e) => '${e.key}: ${e.value} days')
                        .join('\n'),
                  ),
                  const SizedBox(height: 20),
                  // Apply Leave Button
                  ElevatedButton(
                    onPressed: () {
                      _navigateToApplyLeave(context);
                    },
                    child: const Text('Apply Leave'),
                  ),
                  const SizedBox(height: 10),
                  // Leave Status Button
                  ElevatedButton(
                    onPressed: () {
                      _navigateToLeaveStatus(context);
                    },
                    child: const Text('Leave Status'),
                  ),
                ],
              ),
            ),
    );
  }

  // Reusable Card Widget
  Widget _buildCard({
    required String title,
    required String content,
    Function()? onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Card(
          elevation: 4,
          margin: const EdgeInsets.symmetric(horizontal: 8),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Text(
                  content,
                  style: const TextStyle(fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Navigate to Apply Leave Screen
  void _navigateToApplyLeave(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ApplyLeaveScreen()),
    );
  }

  // Navigate to Leave Status Screen
  void _navigateToLeaveStatus(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const LeaveStatusScreen()),
    );
  }
}

// Apply Leave Screen
class ApplyLeaveScreen extends StatelessWidget {
  const ApplyLeaveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Apply Leave')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Apply Leave Screen',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Leave Status Screen
class LeaveStatusScreen extends StatelessWidget {
  const LeaveStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Leave Status')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Leave Status Screen',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
