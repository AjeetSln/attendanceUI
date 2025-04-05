import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _idController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String _role = 'employee';
  bool _isLoading = false;
  bool _passwordVisible = false;

  // Save the authentication token
  Future<void> saveAuthToken(String token) async {
    await _storage.write(key: 'auth_token', value: token);
  }

  // Save the user role
  Future<void> saveUserRole(String role) async {
    await _storage.write(key: 'user_role', value: role);
  }

  // Save the login timestamp
  Future<void> saveLoginTimestamp() async {
    final DateTime now = DateTime.now();
    await _storage.write(key: 'login_time', value: now.toIso8601String());
  }

  // Check if the token is expired
  Future<void> checkTokenExpiry() async {
    final String? loginTime = await _storage.read(key: 'login_time');
    if (loginTime != null) {
      final DateTime loginDateTime = DateTime.parse(loginTime);
      final DateTime now = DateTime.now();

      // If 20 days have passed, auto-logout the user
      if (now.difference(loginDateTime).inDays >= 20) {
        await _storage.deleteAll(); // Clear all saved data
        Navigator.pushReplacementNamed(context, '/login'); // Navigate to login
      }
    }
  }

  // Logout function
  Future<void> logout() async {
    await _storage.deleteAll(); // Clear all saved data
    Navigator.pushReplacementNamed(
        context, '/login'); // Navigate to login screen
  }

  // Login function
  Future<void> _login() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });
      final url = Uri.parse('https://advancetechsolution.co/api2/auth/login');
      final body = {
        'password': _passwordController.text,
        'role': _role,
        if (_role == 'employee') 'employeeId': _idController.text,
        if (_role == 'admin' || _role == 'super-admin')
          'email': _idController.text,
      };

      try {
        final response = await http.post(
          url,
          headers: {'Content-Type': 'application/json'},
          body: json.encode(body),
        );
        final responseData = json.decode(response.body);

        if (response.statusCode == 200 && responseData['token'] != null) {
          await saveAuthToken(responseData['token']);
          await saveUserRole(_role);
          await saveLoginTimestamp(); // Save login timestamp

          // Navigate based on role
          if (_role == 'super-admin') {
            Navigator.pushReplacementNamed(context, '/superAdminDashboard');
          } else if (_role == 'admin') {
            Navigator.pushReplacementNamed(context, '/adminDashboard');
          } else {
            Navigator.pushReplacementNamed(context, '/employeeDashboard');
          }
        } else {
          _showErrorDialog(responseData['message'] ?? 'Login failed');
        }
      } catch (error) {
        _showErrorDialog('An error occurred. Please try again.');
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Show error dialog
  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Error'),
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
    checkTokenExpiry(); // Check token expiry on app start
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Welcome to Advancetech Solution',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.blueAccent,
                  ),
                ),
                const SizedBox(height: 40),
                Form(
                  key: _formKey,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.3),
                          spreadRadius: 5,
                          blurRadius: 7,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Image.asset('assets/images/logo2.png',
                            width: 80, height: 80),
                        const SizedBox(height: 10),
                        const Text(
                          'Advancetech Solution',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 20),
                        DropdownButtonFormField<String>(
                          value: _role,
                          items: const [
                            DropdownMenuItem(
                                value: 'employee', child: Text('Employee')),
                            DropdownMenuItem(
                                value: 'admin', child: Text('Admin')),
                            DropdownMenuItem(
                                value: 'super-admin',
                                child: Text('Super Admin')),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _role = value!;
                              _idController.clear(); // Clear the ID/Email field
                              _passwordController
                                  .clear(); // Clear the password field
                            });
                          },
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: Colors.grey[200],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: _idController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.person),
                            filled: true,
                            fillColor: Colors.grey[200],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            labelText:
                                _role == 'admin' || _role == 'super-admin'
                                    ? 'Email'
                                    : 'Employee ID',
                          ),
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your ${_role == 'admin' || _role == 'super-admin' ? 'email' : 'Employee ID'}';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 15),
                        TextFormField(
                          controller: _passwordController,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.lock),
                            filled: true,
                            fillColor: Colors.grey[200],
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            labelText: 'Password',
                            suffixIcon: IconButton(
                              icon: Icon(
                                _passwordVisible
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  _passwordVisible = !_passwordVisible;
                                });
                              },
                            ),
                          ),
                          obscureText: !_passwordVisible,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Please enter your password';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        _isLoading
                            ? const CircularProgressIndicator()
                            : ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.blue,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                    horizontal: 50,
                                  ),
                                ),
                                onPressed: _login,
                                child: const Text(
                                  'Login',
                                  style: TextStyle(fontSize: 16),
                                ),
                              ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
