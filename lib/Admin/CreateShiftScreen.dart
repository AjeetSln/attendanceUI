import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CreateShiftScreen extends StatefulWidget {
  const CreateShiftScreen({super.key});

  @override
  _CreateShiftScreenState createState() => _CreateShiftScreenState();
}

class _CreateShiftScreenState extends State<CreateShiftScreen> {
  final TextEditingController _shiftNameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  TimeOfDay? _shiftStart;
  TimeOfDay? _shiftEnd;

  Future<void> _selectTime(BuildContext context, bool isStart) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _shiftStart = picked;
        } else {
          _shiftEnd = picked;
        }
      });
    }
  }

  Future<void> _addShift() async {
    // Check if start and end times are selected
    if (_shiftStart == null || _shiftEnd == null) {
      ScaffoldMessenger.of(context).showSnackBar(

        const SnackBar(content: Text("Please select shift start and end times")),
      );
      return;
    }

    // Prepare data
    final String shiftName = _shiftNameController.text;
    final String description = _descriptionController.text;
    final String shiftStart = _shiftStart!.format(context);
    final String shiftEnd = _shiftEnd!.format(context);

    final url = Uri.parse('https://advancetechsolution.co/api2/Shift/register-Shift'); // Replace with your server's URL

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},

        body: jsonEncode({
          'shiftName': shiftName,
          'shiftStart': shiftStart,
          'shiftEnd': shiftEnd,
          'description': description,
        }),
      );

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Shift added successfully")),
        );
        // Clear fields after successful submission
        _shiftNameController.clear();
        _descriptionController.clear();
        setState(() {
          _shiftStart = null;
          _shiftEnd = null;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to add shift")),
        );
      }
    } catch (error) {
      print('Error: $error');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error: Could not connect to server")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shift Management'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Create Shift',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const Text('Shift Name:'),
            TextField(
              controller: _shiftNameController,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Enter shift name',
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Shift Start:'),
                      TextField(
                        readOnly: true,
                        onTap: () => _selectTime(context, true),
                        decoration: InputDecoration(
                          hintText: _shiftStart != null
                              ? _shiftStart!.format(context)
                              : 'Select start time',
                          suffixIcon: const Icon(Icons.access_time),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Shift End:'),
                      TextField(
                        readOnly: true,
                        onTap: () => _selectTime(context, false),
                        decoration: InputDecoration(
                          hintText: _shiftEnd != null
                              ? _shiftEnd!.format(context)
                              : 'Select end time',
                          suffixIcon: const Icon(Icons.access_time),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Text('Description:'),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Enter shift description',
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton(
                onPressed: _addShift,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                ),
                child: const Text('Add Shift'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
