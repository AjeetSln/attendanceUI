import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart'; // For LatLng support
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart'; // Import flutter_secure_storage

class OfficeLocationScreen extends StatefulWidget {
  const OfficeLocationScreen({super.key});

  @override
  _OfficeLocationScreenState createState() => _OfficeLocationScreenState();
}

class _OfficeLocationScreenState extends State<OfficeLocationScreen> {
  String baseUrl = "https://advancetechsolution.co";
  LatLng? selectedLocation;
  double? radius = 500; // Default radius in meters
  LatLng? currentLocation;
  List<Map<String, dynamic>> officeLocations = []; // Store multiple office locations
  TextEditingController officeNameController = TextEditingController();
  String? authToken; // Store the JWT token
  final storage = FlutterSecureStorage(); // Instance of FlutterSecureStorage

  @override
  void initState() {
    super.initState();
    fetchAuthToken(); // Fetch the auth token when the screen is loaded
    fetchOfficeLocations();
    getCurrentLocation(); // Fetch current location on init
  }

  // Fetch the auth token (retrieved from FlutterSecureStorage)
  Future<void> fetchAuthToken() async {
    authToken = await storage.read(key: 'auth_token'); // Retrieve token from secure storage

    if (authToken != null) {
      print("Auth token fetched: $authToken");
    } else {
      print("No auth token found");
    }
  }

  // Fetch all existing office locations
  Future<void> fetchOfficeLocations() async {
    try {
      final url = Uri.parse('$baseUrl/api2/officeLocations');
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $authToken', // Send token with request
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as List;
        setState(() {
          officeLocations = data.map((office) {
            return {
              'name': office['name'], // Added name
              'latitude': office['latitude'],
              'longitude': office['longitude'],
              'radius': office['radius'],
            };
          }).toList();
        });
      } else {
        print("Error fetching office locations: ${response.statusCode}");
      }
    } catch (error) {
      print("Error fetching office locations: $error");
    }
  }

  // Submit a new office location to backend
  Future<void> submitOfficeLocation() async {
    if (selectedLocation == null || officeNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a location and enter office name")),
      );
      return;
    }

    final payload = {
      "name": officeNameController.text, // Added name
      "latitude": selectedLocation!.latitude,
      "longitude": selectedLocation!.longitude,
      "radius": radius,
    };

    try {
      final url = Uri.parse('$baseUrl/api2/officeLocations');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken', // Send token with request
        },
        body: json.encode(payload),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Office location added successfully")),
        );
        fetchOfficeLocations(); // Refresh the list
        officeNameController.clear(); // Clear input field
      } else {
        print("Error adding office location: ${response.statusCode}");
      }
    } catch (error) {
      print("Error adding office location: $error");
    }
  }

  // Determine the admin's current location
  Future<void> getCurrentLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.high);
        setState(() {
          currentLocation = LatLng(position.latitude, position.longitude);
          selectedLocation ??= currentLocation;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location permission denied")),
        );
      }
    } catch (error) {
      print("Error getting current location: $error");
    }
  }

  // Save auth token to FlutterSecureStorage (after successful login or token retrieval)
  Future<void> saveAuthToken(String token) async {
    await storage.write(key: 'auth_token', value: token); // Save token securely
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Manage Office Locations"),
        backgroundColor: Colors.blueAccent,
      ),
      body: Stack(
        children: [
          currentLocation == null
              ? const Center(child: CircularProgressIndicator())
              : FlutterMap(
                  options: MapOptions(
                    center: currentLocation!,
                    zoom: 15.0,
                    onTap: (_, latLng) {
                      setState(() {
                        selectedLocation = latLng;
                      });
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                      subdomains: const ['a', 'b', 'c'],
                    ),
                    MarkerLayer(
                      markers: [
                        if (currentLocation != null)
                          Marker(
                            point: currentLocation!,
                            builder: (ctx) => const Icon(
                              Icons.my_location,
                              color: Colors.green,
                              size: 40,
                            ),
                          ),
                        if (selectedLocation != null)
                          Marker(
                            point: selectedLocation!,
                            builder: (ctx) => const Icon(
                              Icons.location_pin,
                              color: Colors.red,
                              size: 40,
                            ),
                          ),
                        ...officeLocations.map((office) {
                          return Marker(
                            point: LatLng(office['latitude'], office['longitude']),
                            builder: (ctx) => Tooltip(
                              message: office['name'] ?? "Office",
                              child: const Icon(
                                Icons.business,
                                color: Colors.blue,
                                size: 40,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ),
          Positioned(
            bottom: 150,
            left: 20,
            right: 20,
            child: TextField(
              controller: officeNameController,
              decoration: InputDecoration(
                labelText: "Office Name",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 80,
            left: 20,
            right: 20,
            child: DropdownButtonFormField<double>(
              value: radius,
              decoration: InputDecoration(
                labelText: "Radius",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              items: [500.0, 700.0, 1000.0, 1500.0]
                  .map((value) {
                return DropdownMenuItem<double>(
                  value: value,
                  child: Text("$value meters"),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  radius = value;
                });
              },
            )),
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: ElevatedButton(
              onPressed: submitOfficeLocation,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
                backgroundColor: Colors.blue,
              ),
              child: const Text("Add New Office"),
            ),
          ),
        ],
      ),
    );
  }
}
