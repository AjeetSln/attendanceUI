import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class ViewManageShiftsScreen extends StatefulWidget {
  const ViewManageShiftsScreen({Key? key}) : super(key: key);

  @override
  _ViewManageShiftsScreenState createState() => _ViewManageShiftsScreenState();
}

class _ViewManageShiftsScreenState extends State<ViewManageShiftsScreen> {
  List<dynamic> shifts = [];
  bool isLoading = true;
  final String baseUrl = 'https://advancetechsolution.co'; // Environment variable

  @override
  void initState() {
    super.initState();
    fetchShifts();
  }

  // Fetch shifts from the backend
  Future<void> fetchShifts() async {
    try {
      setState(() {
        isLoading = true;
      });
      final response = await http.get(Uri.parse('$baseUrl/api2/Shift/all-shifts'));

      if (response.statusCode == 200) {
        setState(() {
          shifts = json.decode(response.body);
          isLoading = false;
        });
      } else {
        throw Exception('Failed to fetch shifts');
      }
    } catch (error) {
      setState(() {
        isLoading = false;
      });
      showErrorDialog('Error fetching shifts: $error');
    }
  }

  // Delete a shift by ID
  Future<void> deleteShift(String shiftId) async {
    bool confirmDelete = await showConfirmationDialog();
    if (!confirmDelete) return;

    try {
      final response = await http.delete(Uri.parse('$baseUrl/api2/Shift/delete-shift/$shiftId'));

      if (response.statusCode == 200) {
        setState(() {
          shifts.removeWhere((shift) => shift['_id'] == shiftId);
        });
        showSuccessDialog('Shift deleted successfully!');
      } else {
        showErrorDialog('Failed to delete the shift.');
      }
    } catch (error) {
      showErrorDialog('Error deleting shift: $error');
    }
  }

  // Helper function to show error dialog
  Future<void> showErrorDialog(String message) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Helper function to show success dialog
  Future<void> showSuccessDialog(String message) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Success'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  // Helper function to show confirmation dialog
  Future<bool> showConfirmationDialog() async {
    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this shift?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('View & Manage Shifts'),
        backgroundColor: Colors.green,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : shifts.isEmpty
                ? const Center(child: Text('No shifts available.'))
                : ListView.builder(
                    itemCount: shifts.length,
                    itemBuilder: (context, index) {
                      final shift = shifts[index];
                      return Card(
                        child: ListTile(
                          leading: Text('${index + 1}'),
                          title: Text(shift['shiftName'] ?? 'N/A'),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Start: ${shift['shiftStart'] ?? 'N/A'}'),
                              Text('End: ${shift['shiftEnd'] ?? 'N/A'}'),
                              Text('Description: ${shift['description'] ?? 'N/A'}'),
                            ],
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () => deleteShift(shift['_id']),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
