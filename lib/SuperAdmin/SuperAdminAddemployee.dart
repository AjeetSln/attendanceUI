import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:io';

class SuperManageEmployeeScreen extends StatefulWidget {
  const SuperManageEmployeeScreen({super.key});

  @override
  _ManageEmployeeScreenState createState() => _ManageEmployeeScreenState();
}

class _ManageEmployeeScreenState extends State<SuperManageEmployeeScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _mobileController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();
  final TextEditingController _salaryController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _aadharController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  String _staffType = 'regular';
  String _role = 'employee';
  bool _isLoading = false;
  File? _profileImage;
  String? _selectedAdmin;
  List<Map<String, String>> _admins = [];

 final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<void> _showImageSourceDialog() async {
    final ImagePicker picker = ImagePicker();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Image Source'),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final pickedFile =
                  await picker.pickImage(source: ImageSource.camera);
              if (pickedFile != null) {
                setState(() {
                  _profileImage = File(pickedFile.path);
                });
              }
            },
            child: const Text('Camera'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final pickedFile =
                  await picker.pickImage(source: ImageSource.gallery);
              if (pickedFile != null) {
                setState(() {
                  _profileImage = File(pickedFile.path);
                });
              }
            },
            child: const Text('File Manager'),
          ),
        ],
      ),
    );
  }

Future<void> _fetchAdmins() async {
  final url = Uri.parse('https://advancetechsolution.co/api2/auth/admin-list');
  final token = await _storage.read(key: 'auth_token');

  try {
    final response = await http.get(url, headers: {'Authorization': 'Bearer $token'});

    print('Response Status: ${response.statusCode}');  // Log the status code
    print('Response Body: ${response.body}');  // Log the response body to check data

    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);  // Parse response as dynamic list
      setState(() {
        _admins = data.map((admin) {
          return {
            'id': admin['_id'] as String,  // Cast the id as String
            'name': admin['name'] as String // Cast the name as String
          };
        }).toList(); // Convert each admin object into a Map<String, String>
      });
    } else {
      // Show SnackBar for error
      _showSnackBar('Failed to fetch admin list: ${response.statusCode}');
    }
  } catch (error) {
    print('Error fetching admins: $error');  // Log the error
    // Show SnackBar for network error
    _showSnackBar('An error occurred while fetching admins.');
  }
}

void _showSnackBar(String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      duration: const Duration(seconds: 3),
    ),
  );
}


  Future<void> _addEmployee() async {
    if (!_formKey.currentState!.validate()) return;
    if (_profileImage == null) {
    _showDialog('Error', 'Please upload a profile picture.');
    return;
  }

    setState(() => _isLoading = true);

    final url = Uri.parse(
    _role == 'admin'
        ? 'https://advancetechsolution.co/api2/auth/register-admin'
        : 'https://advancetechsolution.co/api2/auth/register-employee',
  );
    final token = await _storage.read(key: 'auth_token');

    if (token == null) {
      _showDialog('Error', 'No authorization token found. Please login first.');
      setState(() => _isLoading = false);
      return;
    }

    final request = http.MultipartRequest('POST', url)
      ..headers['Authorization'] = 'Bearer $token'
      ..fields.addAll({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'password': _passwordController.text.trim(),
        'mobile': _mobileController.text.trim(),
        'category': _categoryController.text.trim(),
        'staffType': _staffType.trim(),
        'salary': _salaryController.text.trim(),
        'address': _addressController.text.trim(),
        'aadhar': _aadharController.text.trim(),
        'role': _role.trim(),
        if (_role == 'employee') 'assignedByAdmin': _selectedAdmin ?? '',
      });

    if (_profileImage != null) {
      request.files.add(await http.MultipartFile.fromPath('profilePic', _profileImage!.path));
    }

    try {
      final response = await request.send();
      final responseData = await http.Response.fromStream(response);

      if (response.statusCode == 201) {
        _showDialog('Success', '$_role added successfully');
        _resetForm();
      } else {
        _showDialog('Error', responseData.body);
      }
    } catch (error) {
      _showDialog('Error', 'An error occurred. Please try again later.');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _formKey.currentState!.reset();
    _nameController.clear();
    _emailController.clear();
    _mobileController.clear();
    _passwordController.clear();
    _categoryController.clear();
    _salaryController.clear();
    _addressController.clear();
    _aadharController.clear();
    setState(() {
      _staffType = 'regular';
      _role = 'employee';
      _profileImage = null;
    });
  }
   Widget _buildAdminDropdown() {
  if (_role == 'employee') {
    // If there are no admins, just return an empty DropdownButtonFormField
    return DropdownButtonFormField<String>(
      value: _selectedAdmin,
      decoration: const InputDecoration(labelText: 'Assign Admin'),
      items: _admins.isNotEmpty
          ? _admins.map((admin) {
              return DropdownMenuItem<String>(
                value: admin['id'],
                child: Text(admin['name']!),
              );
            }).toList()
          : [], // Empty list if no admins available
      onChanged: (value) => setState(() => _selectedAdmin = value),
      validator: (value) {
        // If no admins are available, the validation can be skipped, or it can check if the value is selected.
        if (_admins.isEmpty) {
          return null;  // No need to assign an admin if no admins are available
        }
        if (value == null || value.isEmpty) {
          return 'Please assign an admin';
        }
        return null;
      },
    );
  } else {
    return const SizedBox(); // Empty widget if the role is 'admin'
  }
}


   void _showDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  @override
void initState() {
  super.initState();
  _fetchAdmins(); // Fetch admin list on screen load
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Employee Management')),
      body: AbsorbPointer(
        absorbing: _isLoading,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              children: [
                _buildTextField(_nameController, 'Name', r'^[A-Za-z\s]+$', 'Name must contain only letters and spaces'),
                _buildTextField(_emailController, 'Email', r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$', 'Enter a valid email'),
                _buildTextField(_mobileController, 'Mobile', r'^[0-9]{10}$', 'Mobile number must be 10 digits'),
                _buildTextField(_passwordController, 'Password', null, 'Enter a valid password', obscureText: true),
                _buildTextField(_categoryController, 'Category', null, 'Enter a category'),
                _buildTextField(_salaryController, 'Hourly Salary', r'^[0-9]+$', 'Enter a valid salary amount', isNumber: true),
                _buildTextField(_addressController, 'Address', null, null, optional: true),
                _buildTextField(_aadharController, 'Aadhar Number', r'^[0-9]{12}$', 'Aadhar number must be 12 digits'),
                _buildDropdownField('Staff Type', ['regular', 'field'], _staffType, (value) => setState(() => _staffType = value!)),
                _buildDropdownField('Role', ['admin', 'employee'], _role, (value) => setState(() => _role = value!)),
                const SizedBox(height: 10),
                _buildAdminDropdown(),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ElevatedButton(
                      onPressed:  _showImageSourceDialog,
                      child: const Text('Upload Profile Image'),
                    ),
                    const SizedBox(width: 10),
                    _profileImage != null
                        ? const Text('Profile Image Selected')
                        : const Text('No Image Selected'),
                  ],
                ),
                const SizedBox(height: 20),
                _isLoading
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                        onPressed: _addEmployee,
                        child: const Text('Add Employee'),
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, String? pattern, String? errorMsg,
      {bool obscureText = false, bool isNumber = false, bool optional = false}) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      obscureText: obscureText,
      validator: optional
          ? null
          : (value) {
              if (value == null || value.isEmpty) return 'Please enter $label';
              if (pattern != null && !RegExp(pattern).hasMatch(value)) return errorMsg;
              return null;
            },
    );
  }

  Widget _buildDropdownField(String label, List<String> options, String currentValue, ValueChanged<String?> onChanged) {
    return DropdownButtonFormField<String>(
      value: currentValue,
      decoration: InputDecoration(labelText: label),
      items: options.map((type) {
        return DropdownMenuItem<String>(
          value: type,
          child: Text(type[0].toUpperCase() + type.substring(1)),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}

