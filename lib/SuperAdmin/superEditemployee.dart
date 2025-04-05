import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:image_picker/image_picker.dart';

import 'super_employee_list.dart';

class SuperEditEmployeeScreen extends StatefulWidget {
  final dynamic employee; // Employee data passed to the screen

  const SuperEditEmployeeScreen({super.key, required this.employee});

  @override
  State<SuperEditEmployeeScreen> createState() => _EditEmployeeScreenState();
}

class _EditEmployeeScreenState extends State<SuperEditEmployeeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _storage = const FlutterSecureStorage();
  final ImagePicker _picker = ImagePicker();

  late String name;
  late String email;
  late String mobile;
  late String category;
  late String password;
  late String staffType;
  late String address;
  late String aadhar;
  late int salary;
  bool _isPasswordVisible = false;
  bool _isLoading = false; // Track loading state
  File? _profilePic;

  @override
  void initState() {
    super.initState();
    final employee = widget.employee;
    name = employee['name'] ?? 'Unknown';
    email = employee['email'] ?? '';
    mobile = employee['mobile'] ?? '';
    password = employee['password'] ?? '';
    category = employee['category'] ?? '';
    staffType = employee['staffType'] ?? 'regular';
    address = employee['address'] ?? '';
    aadhar = employee['aadhar'] ?? '';
    salary = employee['salary'] ?? 0;
  }

  Future<void> updateEmployee() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true; // Set loading to true when request starts
    });

    try {
      final token = await _storage.read(key: 'auth_token');
      var request = http.MultipartRequest(
        'PUT',
        Uri.parse(
            'https://advancetechsolution.co/api2/auth/employees/${widget.employee['_id']}'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['name'] = name;
      request.fields['email'] = email;
      request.fields['mobile'] = mobile;
      request.fields['category'] = category;
      request.fields['staffType'] = staffType;
      request.fields['address'] = address;
      request.fields['aadhar'] = aadhar;
      request.fields['salary'] = salary.toString();

      // Only include the password field if it's not empty
      if (password.isNotEmpty) {
        request.fields['password'] = password;
      }

      // Only add the profilePic field if a new photo is selected
      if (_profilePic != null) {
        request.files.add(
            await http.MultipartFile.fromPath('profilePic', _profilePic!.path));
      }

      final response = await request.send();

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Employee updated successfully!')),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (context) => const SuperEmployeeListScreen()),
        );
      } else {
        // Handle server response errors
        final responseBody = await response.stream.bytesToString();
        debugPrint('Error Response: $responseBody');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to update employee')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false; // Set loading to false after request completes
      });
    }
  }

  // Function to pick a new profile picture from camera or gallery
  Future<void> _pickProfilePic() async {
    final pickedFile = await showDialog<File>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Option'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Pick from Gallery'),
              onTap: () async {
                final file =
                    await _picker.pickImage(source: ImageSource.gallery);
                Navigator.pop(context, file != null ? File(file.path) : null);
              },
            ),
            ListTile(
              title: const Text('Capture with Camera'),
              onTap: () async {
                final file =
                    await _picker.pickImage(source: ImageSource.camera);
                Navigator.pop(context, file != null ? File(file.path) : null);
              },
            ),
          ],
        ),
      ),
    );

    if (pickedFile != null) {
      setState(() {
        _profilePic = pickedFile;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Employee'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              // Profile Picture
              GestureDetector(
                onTap: _pickProfilePic,
                child: CircleAvatar(
                  radius: 50, // The radius of the CircleAvatar
                  backgroundColor:
                      Colors.grey[200], // Background color if no image
                  child: ClipOval(
                    child: _profilePic != null
                        ? Image.file(
                            _profilePic!,
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover, // Ensure image covers the circle
                          )
                        : widget.employee['profilePic'] != null &&
                                widget.employee['profilePic'].isNotEmpty
                            ? Image.network(
                                widget.employee['profilePic'],
                                width: 100,
                                height: 100,
                                fit: BoxFit
                                    .cover, // Ensure image covers the circle
                              )
                            : Icon(
                                Icons.camera_alt,
                                size: 50,
                                color: Colors
                                    .grey[600], // Icon color when no image
                              ),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Other fields like name, email, etc.
              TextFormField(
                initialValue: name,
                decoration: const InputDecoration(labelText: 'Name'),
                onChanged: (value) => name = value,
                validator: (value) =>
                    value == null || value.isEmpty ? 'Name is required' : null,
              ),

              // Email Field
              TextFormField(
                initialValue: email,
                decoration: const InputDecoration(labelText: 'Email'),
                onChanged: (value) => email = value,
                validator: (value) => value == null || !value.contains('@')
                    ? 'Enter a valid email'
                    : null,
              ),
              TextFormField(
                initialValue: password, // Show the current password
                obscureText: !_isPasswordVisible, // Toggle visibility
                decoration: InputDecoration(
                  labelText: 'Password (Optional)',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isPasswordVisible
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        _isPasswordVisible =
                            !_isPasswordVisible; // Toggle visibility
                      });
                    },
                  ),
                ),
                onChanged: (value) => password = value, // Update password
                // Make password optional
                validator: (value) {
                  if (value != null && value.isNotEmpty && value.length < 6) {
                    return 'Password must be at least 6 characters';
                  }
                  return null; // No error for empty passwords
                },
              ),

              // Mobile Field
              TextFormField(
                initialValue: mobile,
                decoration: const InputDecoration(labelText: 'Mobile'),
                onChanged: (value) => mobile = value,
                validator: (value) => value == null || value.isEmpty
                    ? 'Mobile is required'
                    : null,
              ),

              // Category Field
              TextFormField(
                initialValue: category,
                decoration: const InputDecoration(labelText: 'Category'),
                onChanged: (value) => category = value,
              ),

              // Staff Type Dropdown
              DropdownButtonFormField<String>(
                value: staffType,
                decoration: const InputDecoration(labelText: 'Staff Type'),
                items: ['regular', 'field']
                    .map((type) => DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        ))
                    .toList(),
                onChanged: (value) => setState(() {
                  staffType = value!;
                }),
              ),

              // Address Field
              TextFormField(
                initialValue: address,
                decoration: const InputDecoration(labelText: 'Address'),
                onChanged: (value) => address = value,
                validator: (value) => value == null || value.isEmpty
                    ? 'Address is required'
                    : null,
              ),

              // Aadhar Field
              TextFormField(
                initialValue: aadhar,
                decoration: const InputDecoration(labelText: 'Aadhar'),
                onChanged: (value) => aadhar = value,
                validator: (value) => value == null || value.isEmpty
                    ? 'Aadhar is required'
                    : null,
              ),

              // Salary Field
              TextFormField(
                initialValue: salary.toString(),
                decoration: const InputDecoration(labelText: 'Salary'),
                keyboardType: TextInputType.number,
                onChanged: (value) => salary = int.tryParse(value) ?? 0,
                validator: (value) =>
                    value == null || int.tryParse(value) == null
                        ? 'Enter a valid salary'
                        : null,
              ),
              // Other fields omitted for brevity...

              const SizedBox(height: 20),
              _isLoading // If loading, show CircularProgressIndicator
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: updateEmployee,
                      child: const Text('Save Changes'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
