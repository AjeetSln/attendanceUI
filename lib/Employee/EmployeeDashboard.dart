import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:intl/intl.dart';
import 'MonthlyStatus.dart';
import 'ViewProfile.dart';
import 'checkShift_status.dart';
import 'statusEmployee.dart';

// import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

class EmployeeDashboard extends StatefulWidget {
  const EmployeeDashboard({super.key});

  @override
  _EmployeeDashboardState createState() => _EmployeeDashboardState();
}

class _EmployeeDashboardState extends State<EmployeeDashboard> {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String? employeeId;
  double? distanceFromOffice; // Store distance in meters
  String? name;
  String? category;
  String? capturedBase64Image;
  String? staffType;
  String? profilePicUrl;
  String baseUrl = "https://advancetechsolution.co";
  String? shiftStartTime;
  String? shiftEndTime;
  String checkInTime = "-";
  String checkOutTime = "-";
  String hoursWorked = "-";

  bool isLoading = true;
  List<Map<String, dynamic>> shifts = [];
  double? authorizedLatitude;
  double? authorizedLongitude;
  double? geofenceRadius;
  LatLng? currentLocation;
  bool isCheckedIn = false;
  bool isCheckedOut = false;
  late String formattedDate;
  CameraController? _cameraController;
  List<CameraDescription>? cameras;
  bool isCameraInitialized = false;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(DateTime.now());
    _startDateTimeUpdater();
    loadUserData();
    initializeCamera();
    getCurrentShiftStatus();
    fetchAttendance();
    loadOfficeLocation().then((_) {
      _isWithinGeofence(); // Call geofence check only after the office location is loaded
      _loadCheckInStatus();
    });
  }

  Future<void> _loadCheckInStatus() async {
    final checkInStatus = await _storage.read(key: 'isCheckedIn');
    setState(() {
      isCheckedIn = checkInStatus ==
          'true'; // If "true" is saved, set checked in, else false
    });
  }

  void _startDateTimeUpdater() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        formattedDate = DateFormat('dd/MM/yyyy h:mm a').format(DateTime.now());
      });
    });
  }

  Future<void> loadUserData() async {
    final token = await _storage.read(key: 'auth_token');
    if (token == null) {
      Navigator.pushReplacementNamed(context, '/login');
      return;
    }

    final url = Uri.parse('$baseUrl/api2/auth/profile');
    try {
      final response = await http.get(url, headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      }).timeout(
          const Duration(seconds: 5)); // Add timeout to limit waiting time

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        setState(() {
          employeeId = data['employeeId'];
          name = data['name'];
          category = data['category'];
          staffType = data['staffType'] ?? 'unknown'; // Default fallback
          profilePicUrl = data['profilePic'].startsWith('http')
              ? data['profilePic']
              : '$baseUrl/uploads/profile-pics/${data['profilePic']}';
        });

        loadEmployeeShift(); // Call after state update to ensure UI refresh
      } else {
        print("Error fetching user data: ${response.statusCode}");
      }
    } catch (error) {
      print("Error fetching user data: $error");
    }
  }

  Future<void> fetchAttendance() async {
    final token = await _storage.read(key: 'auth_token');
    if (token == null) {
      print("Token not found");
      setState(() {
        isLoading = false;
      });
      return;
    }

    final uri = Uri.parse('https://advancetechsolution.co/api2/attendance');

    try {
      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      print("Response status: ${response.statusCode}");
      print("Response body: ${response.body}");

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);

        if (responseData['success'] && responseData['data'] != null) {
          // Check if data array is not empty
          if (responseData['data'].isNotEmpty) {
            final record = responseData['data'][0];

            setState(() {
              checkInTime = record['checkInTime'] ?? "-";
              checkOutTime = record['checkOutTime'] ?? "-";
              hoursWorked = record['hoursWorked'] != null
                  ? record['hoursWorked'].toString()
                  : "-";
            });
          } else {
            setState(() {
              checkInTime = "-";
              checkOutTime = "-";
              hoursWorked = "-";
            });
          }
        } else {
          print("Error: No attendance data found or success is false");
          setState(() {
            checkInTime = "-";
            checkOutTime = "-";
            hoursWorked = "-";
          });
        }
      } else {
        print(
            "Error: Failed to fetch attendance data. Status code: ${response.statusCode}");
        setState(() {
          checkInTime = "-";
          checkOutTime = "-";
          hoursWorked = "-";
        });
      }
    } catch (error) {
      print("Error fetching attendance: $error");
      setState(() {
        checkInTime = "-";
        checkOutTime = "-";
        hoursWorked = "-";
      });
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  // Load employee shift times from backend API
  // Future<void> loadEmployeeShift() async {
  //   final token = await _storage.read(key: 'auth_token');
  //   if (token == null) {
  //     print('Error: Token is null');
  //     return;
  //   }

  //   final url = Uri.parse('$baseUrl/api/Shift/employee-shift/$employeeId');
  //   print('Requesting shift data for Employee ID: $employeeId');

  //   try {
  //     // Add a timeout to ensure faster response
  //     final response = await http.get(
  //       url,
  //       headers: {
  //         'Authorization': 'Bearer $token',
  //       },
  //     ).timeout(const Duration(seconds: 3)); // Timeout after 3 seconds

  //     if (response.statusCode == 200) {
  //       final List<dynamic> data = json.decode(response.body);

  //       // Parse the shifts and handle them accordingly
  //       setState(() {
  //         shifts = data.map((shift) {
  //           return {
  //             'shiftName': shift['shiftName'],
  //             'shiftStart': DateTime.parse(shift['shiftStart']),
  //             'shiftEnd': DateTime.parse(shift['shiftEnd']),
  //             'assignedDate': DateTime.parse(shift['assignedDate']),
  //             'description': shift['description'],
  //           };
  //         }).toList();
  //       });

  //       print('Shifts loaded successfully');
  //       print('Shifts: $shifts');
  //     } else {
  //       print("Error fetching employee shifts: ${response.statusCode}");
  //       print("Response body: ${response.body}");
  //     }
  //   } catch (error) {
  //     print("Error fetching employee shifts: $error");
  //   }
  // }

  // Load office location from backend API
  Future<void> loadOfficeLocation() async {
    final token = await _storage.read(key: 'auth_token');
    if (token == null) return;

    final url = Uri.parse('$baseUrl/api2/auth/employees/$employeeId');
    try {
      // Add a timeout to ensure faster response
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 5)); // Timeout after 5 seconds

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['officeLocation']['latitude'] != null &&
            data['officeLocation']['longitude'] != null) {
          setState(() {
            authorizedLatitude = data['officeLocation']['latitude'];
            authorizedLongitude = data['officeLocation']['longitude'];
            geofenceRadius = data['officeLocation']['radius'].toDouble();
          });
          print("Office Location: $authorizedLatitude, $authorizedLongitude");
        } else {
          print("Office location data is missing or invalid.");
        }
      } else {
        print("Error fetching office location: ${response.statusCode}");
      }
    } catch (error) {
      // Timeout or any error in fetching
      print("Error fetching office location: $error");
    }
  }

  // Check and request location permissions before getting location
  Future<void> _checkLocationPermission() async {
    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text("Location permission is required to mark attendance.")),
        );
        return;
      }
    }
    await _getCurrentLocation(); // Call this only after permission is granted
  }

  // Get current location
  // Get current location
  Future<void> _getCurrentLocation() async {
    try {
      // Set a timeout for fetching the location to avoid long waiting times
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy:
            LocationAccuracy.medium, // Lower accuracy for faster response
      ).timeout(const Duration(seconds: 5)); // Timeout after 5 seconds

      setState(() {
        currentLocation = LatLng(position.latitude, position.longitude);
      });

      print('Location fetched: ${position.latitude}, ${position.longitude}');
    } catch (e) {
      print("Error getting location: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to get location: $e")),
      );
    }
  }

  Future<void> loadEmployeeShift() async {
    final token = await _storage.read(key: 'auth_token');
    if (token == null) {
      print('Error: Token is null');
      return;
    }

    final url = Uri.parse('$baseUrl/api2/Shift/employee-shift/$employeeId');
    print('Requesting shift data for Employee ID: $employeeId');

    try {
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);

        setState(() {
          shifts = data.map((shift) {
            DateTime? shiftStart;
            DateTime? shiftEnd;
            DateTime? assignedDate;

            // Parse shiftStart using DateFormat
            try {
              final timeFormat =
                  DateFormat('h:mm a'); // 12-hour format (with AM/PM)

              if (shift['shiftStart'] != null) {
                shiftStart = timeFormat.parse(shift['shiftStart']);
                shiftStart = DateTime(
                  DateTime.now().year,
                  DateTime.now().month,
                  DateTime.now().day,
                  shiftStart.hour,
                  shiftStart.minute,
                );
              } else {
                print('Invalid shiftStart format: ${shift['shiftStart']}');
              }
            } catch (e) {
              print('Error parsing shiftStart: $e');
            }

            // Parse shiftEnd using DateFormat
            try {
              final timeFormat =
                  DateFormat('h:mm a'); // 12-hour format (with AM/PM)
              if (shift['shiftEnd'] != null) {
                shiftEnd = timeFormat.parse(shift['shiftEnd']);
                shiftEnd = DateTime(
                  DateTime.now().year,
                  DateTime.now().month,
                  DateTime.now().day,
                  shiftEnd.hour,
                  shiftEnd.minute,
                );

                // If shiftEnd is before shiftStart, add one day to shiftEnd (to handle overnight shift)
                if (shiftEnd.isBefore(shiftStart!)) {
                  shiftEnd = shiftEnd.add(Duration(days: 1));
                }
              } else {
                print('Invalid shiftEnd format: ${shift['shiftEnd']}');
              }
            } catch (e) {
              print('Error parsing shiftEnd: $e');
            }

            // Parse assignedDate
            try {
              assignedDate = DateTime.parse(shift['assignedDate']).toLocal();
            } catch (e) {
              print('Error parsing assignedDate: $e');
            }

            return {
              'shiftName': shift['shiftName'] ?? 'No Name Provided',
              'shiftId': shift['shiftId'],
              'shiftStart': shiftStart,
              'shiftEnd': shiftEnd,
              'assignedDate': assignedDate,
              'description': shift['description'] ?? 'No description provided',
            };
          }).toList();
        });

        print('Shifts loaded successfully');
        print('Shifts data: $shifts');
      } else {
        print("Error fetching employee shifts: ${response.statusCode}");
        print("Response body: ${response.body}");
      }
    } catch (error) {
      print("Error fetching employee shifts: $error");
    }
  }Future<void> markAttendance(String attendanceType) async {
  final token = await _storage.read(key: 'auth_token');
  if (employeeId == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Employee ID is missing.")),
    );
    return;
  }

  try {
    // Fetch employee shifts first
    await loadEmployeeShift();

    final now = DateTime.now().toLocal(); // Ensure local time is used
    print('Current Time: $now'); // Debugging current time

    // Find the current active shift based on the current time
    final currentShift = shifts.firstWhere(
      (shift) {
        final shiftStart = shift['shiftStart'] as DateTime?;
        final shiftEnd = shift['shiftEnd'] as DateTime?;

        print("Checking shift: ${shift['shiftName']}"); // Debug each shift
        print("Shift Start: $shiftStart, Shift End: $shiftEnd");

        return _isWithinShiftTime(shiftStart, shiftEnd, now);
      },
      orElse: () =>
          <String, dynamic>{}, // Return empty map if no shift is found
    );

    // Check if no shift was found
    if (currentShift.isEmpty) {
      print("No matching shift found");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("No active shift found for this employee")),
      );
      return;
    }

    print("Matched Shift: ${currentShift['shiftName']}");

    // Check if the employee is within the shift time and geofence
    Map<String, dynamic>? locationData;
    if (staffType == 'regular') {
      final isWithinGeofence = await _isWithinGeofence();
      final isWithinShift = _isWithinShiftTime(
        currentShift['shiftStart'] as DateTime?,
        currentShift['shiftEnd'] as DateTime?,
        now,
      );

      if (!isWithinGeofence || !isWithinShift) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("You are outside the geofence or shift time")),
        );
        return;
      }

      await _checkLocationPermission();

      locationData = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).then((position) {
        return {
          'latitude': position.latitude,
          'longitude': position.longitude,
        };
      });
    } else if (staffType == 'field') {
      locationData = await _getFieldStaffLocation();
    }

    if (locationData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Unable to fetch location data.")),
      );
      return;
    }

    // Send the attendance data with shiftName
    final response = await _sendAttendanceData(
      attendanceType,
      locationData,
      token,
      currentShift['shiftName'],
      currentShift['shiftId'],
    );

    if (response.statusCode == 200) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("$attendanceType marked successfully")),
      );
      _handleAttendanceStatus(attendanceType);
    } else {
      _handleErrorResponse(response);
    }
  } catch (error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Error marking $attendanceType: $error")),
    );
  }
}

bool _isWithinShiftTime(DateTime? shiftStart, DateTime? shiftEnd, DateTime now) {
  if (shiftStart == null || shiftEnd == null) {
    return false;
  }

  // Extract only the time part (ignore the date)
  var startTime = DateTime(now.year, now.month, now.day, shiftStart.hour, shiftStart.minute);
  var endTime = DateTime(now.year, now.month, now.day, shiftEnd.hour, shiftEnd.minute);

  // If end time is before start time, it means the shift spans across midnight (overnight shift).
  if (endTime.isBefore(startTime)) {
    // Add 1 day to shift end time
    endTime = DateTime(now.year, now.month, now.day + 1, shiftEnd.hour, shiftEnd.minute);
  }

  print("Comparing current time with start: $startTime and end: $endTime"); // Debug comparison

  // Check if current time is between shift start and end time
  if (now.isAfter(startTime) && now.isBefore(endTime)) {
    return true;
  }

  return false;
}




  Future<http.Response> _sendAttendanceData(
    String attendanceType,
    Map<String, dynamic>? locationData,
    String? token,
    String shiftName,
    String shiftId,
  ) async {
    final url = Uri.parse('$baseUrl/api2/markAttendance');
    return await http.post(
      url,
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({
        'employeeId': employeeId,
        'location': {
          'latitude': locationData?['latitude'],
          'longitude': locationData?['longitude'],
        },
        'timestamp': DateTime.now().toIso8601String(),
        'type': attendanceType,
        'shiftName': shiftName, // Sending shiftName along with attendance data
        'shiftId': shiftId,
      }),
    );
  }

  void _handleAttendanceStatus(String attendanceType) {
    setState(() {
      isCheckedIn = attendanceType == "Check-In";
      getCurrentShiftStatus();
    });
    _storage.write(key: 'isCheckedIn', value: isCheckedIn.toString());
    fetchAttendance();
  }

  void _handleErrorResponse(http.Response response) {
    final Map<String, dynamic> responseBody = jsonDecode(response.body);
    final errorMessage = responseBody['error'] ?? 'An unknown error occurred';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
    );
  }

  Future<Map<String, dynamic>?> _getFieldStaffLocation() async {
    try {
      // Fetch current location
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      final lat = position.latitude;
      final lng = position.longitude;

      // Use Nominatim API (OpenStreetMap) for reverse geocoding
      final nominatimUrl = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng',
      );
      final response = await http.get(nominatimUrl);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return {
          "latitude": lat,
          "longitude": lng,
          "address": data['display_name'] ?? "Unknown Location",
        };
      }

      // Return fallback if address is not found
      return {
        "latitude": lat,
        "longitude": lng,
        "address": "Unknown Location",
      };
    } catch (e) {
      print("Error fetching location: $e");
      return null;
    }
  }

  Future<bool> _isWithinGeofence() async {
    if (authorizedLatitude == null || authorizedLongitude == null) {
      print("Geofence not configured properly.");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Office location not configured.")),
      );
      return false; // Invalid geofence configuration
    }

    // First, check location permission
    await _checkLocationPermission();

    try {
      // Only proceed to get the current position if permission is granted
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      print("Current Location: ${position.latitude}, ${position.longitude}");

      double distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        authorizedLatitude!,
        authorizedLongitude!,
      );
      print("Distance from geofence center: $distance meters");
      setState(() {
        distanceFromOffice = distance;
      });

      // Adjusting tolerance
      const double tolerance = 100.0; // increased tolerance to 100 meters
      if (distance <= geofenceRadius! + tolerance) {
        print("Inside geofence with tolerance.");
        return true;
      } else {
        print("Outside geofence with tolerance");
        return false;
      }
    } catch (e) {
      print("Error checking geofence: $e");
      return false;
    }
  }
//   Map<String, dynamic> getCurrentShift() {
//   // This should return the active shift based on the current time
//   return shifts.firstWhere(
//     (shift) =>
//         shift['shiftStart'].isBefore(DateTime.now()) &&
//         shift['shiftEnd'].isAfter(DateTime.now()), // Adjust condition to find the active shift
//     orElse: () => {}, // Return empty map if no matching shift is found
//   );
// }

// Method to show loading dialog with text
  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible:
          false, // Prevent closing the dialog by tapping outside
      builder: (BuildContext context) {
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(), // Show a loading spinner
              SizedBox(height: 5),
              Text(
                "Please wait...! While Attendance Marking!",
                style: TextStyle(
                  fontSize: 14, // Make the text smaller
                  color: Colors.black, // Set text color to black
                ),
              ),
            ],
          ),
        );
      },
    );
  }

// Method to close the loading dialog
  void _closeLoadingDialog() {
    Navigator.pop(context); // Close the dialog
  }

// Updated _showAttendanceOptions method
  void _showAttendanceOptions() async {
    final shiftStatus =
        await getCurrentShiftStatus(); // API call to fetch current shift status
    print("Shift Status: $shiftStatus");
    // if (shiftStatus['shiftName'] == null) {
    //   // Show a snackbar message if no shift is found
    //   ScaffoldMessenger.of(context).showSnackBar(
    //     SnackBar(content: Text(shiftStatus['status'] ?? 'No shift found')),
    //   );
    //   return; // Exit if no shift found
    // }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text("Mark Attendance"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  isCameraInitialized
                      ? ClipOval(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: CameraPreview(_cameraController!),
                          ),
                        )
                      : const Center(child: CircularProgressIndicator()),
                  const SizedBox(height: 10),
                  Text("Shift: ${shiftStatus['shiftName']}"),
                  Text("Status: ${shiftStatus['status']}"),
                ],
              ),
              actions: [
                // Enable "Check-In" if status is "Not Checked-In"
                if (shiftStatus['status'] == 'Not Checked-In')
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      _showLoadingDialog();
                      try {
                        await _captureAndVerifyFace("Check-In");
                        _closeLoadingDialog(); // Close the loading dialog on success
                      } catch (e) {
                        _closeLoadingDialog(); // Close the loading dialog on error
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Error: $e")),
                        );
                      }
                    },
                    child: const Text("Check-In"),
                  ),
                // Enable "Check-Out" if status is "Checked-In"
                if (shiftStatus['status'] == 'Checked-In')
                  TextButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      _showLoadingDialog(); // Show loading dialog
                      try {
                        await _captureAndVerifyFace("Check-Out");
                        _closeLoadingDialog(); // Close the loading dialog on success
                      } catch (e) {
                        _closeLoadingDialog(); // Close the loading dialog on error
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Error: $e")),
                        );
                      }
                    },
                    child: const Text("Check-Out"),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Future<Map<String, dynamic>> getCurrentShiftStatus() async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api2/getCurrentShiftStatus'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(
            {'employeeId': '$employeeId'}), // Replace with actual employee ID
      );

      if (response.statusCode == 200) {
        final responseBody = jsonDecode(response.body);
        print("Backend Response: $responseBody"); // Debug log to check response

        final currentShift = responseBody['currentShift'];
        if (currentShift != null) {
          return currentShift;
        } else {
          // If no current shift, return a custom message and status
          return {
            'shiftName': 'No any Shift Found At this time',
            'status': 'No current shift found at this time',
          };
        }
      } else {
        throw Exception('Failed to fetch shift status');
      }
    } catch (e) {
      print("Error fetching shift status: $e");
      return {};
    }
  }

// Initialize camera
  Future<void> initializeCamera() async {
    try {
      cameras = await availableCameras();
      CameraDescription frontCamera = cameras!.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
      );

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.high,
      );
      await _cameraController!.initialize();

      setState(() {
        isCameraInitialized = true;
      });
    } catch (e) {
      print("Error initializing camera: $e");
    }
  }

  Future<void> _captureAndVerifyFace(String attendanceType) async {
    try {
      if (_cameraController == null ||
          !_cameraController!.value.isInitialized) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Camera is not initialized.")),
        );
        return;
      }

      // Show loading indicator immediately
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      // Capture image and upload to Cloudinary in parallel
      XFile file = await _cameraController!.takePicture();
      File imageFile = File(file.path);

      // Start image upload and verification concurrently
      final imageUploadFuture = uploadImageToCloudinary(imageFile);
      final verifyFaceFuture = imageUploadFuture
          .then((imageUrl) => verifyFace(employeeId!, imageUrl));

      // Wait for both operations to complete
      await Future.wait([imageUploadFuture, verifyFaceFuture]);

      // Mark attendance only after successful verification
      await markAttendance(attendanceType);

      setState(() {
        isCheckedIn = attendanceType == "Check-In" ? true : false;
      });

      Navigator.pop(context); // Dismiss loading indicator
    } catch (e) {
      Navigator.pop(context); // Close the loading indicator
      print("Error during face verification or image capture: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error capturing or verifying face.")),
      );
    }
  }

// Upload Image to Cloudinary
  Future<String> uploadImageToCloudinary(File imageFile) async {
    final url =
        Uri.parse('https://api.cloudinary.com/v1_1/dhzpff0ju/image/upload');
    const preset = 'ml_default';

    try {
      var request = http.MultipartRequest('POST', url)
        ..fields['upload_preset'] = preset
        ..files.add(await http.MultipartFile.fromPath('file', imageFile.path));

      var response = await request.send();

      if (response.statusCode == 200) {
        var responseData = await response.stream.bytesToString();
        var jsonData = jsonDecode(responseData);
        return jsonData['secure_url'];
      } else {
        print('Cloudinary upload failed: ${response.statusCode}');
        throw Exception('Failed to upload image');
      }
    } catch (error) {
      print('Error uploading image to Cloudinary: $error');
      throw Exception('Error uploading image');
    }
  }

// Verify Face via Backend
  Future<void> verifyFace(String employeeId, String imageUrl) async {
    final url = Uri.parse('$baseUrl/api2/verifyFace');

    try {
      // Prepare the JSON payload
      Map<String, dynamic> data = {
        'employeeId': employeeId,
        'capturedImageUrl': imageUrl, // Use the Cloudinary image URL
      };

      // Send the POST request with optimized headers and async error handling
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(data),
      );

      if (response.statusCode == 200) {
        // Success Response
        print('Face matched and attendance marked.');
      } else {
        // Error response from backend
        print('Error: ${response.statusCode} - ${response.body}');
        throw Exception('Face verification failed.');
      }
    } catch (e) {
      // Log and rethrow the error
      print("Error during request: $e");
      throw Exception('Failed to verify face.');
    }
  }

  Future<void> _logout() async {
    await _storage.delete(key: 'auth_token');
    Navigator.pushReplacementNamed(context, '/login');
  }

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext context) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Check Your Shift'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => ShiftAssignmentsScreen(
                          loggedInEmployeeId: employeeId!)),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () {
                Navigator.pop(context);
                _logout();
              },
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double screenWidth = MediaQuery.of(context).size.width;
    double screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 107, 246, 100),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Image.asset(
              'assets/images/logo2.png',
              height: screenHeight * 0.04,
            ),
            const SizedBox(width: 8),
            Text(
              'Advancetech Solutions',
              style: TextStyle(
                fontSize: screenWidth * 0.04,
                fontWeight: FontWeight.bold,
                color: const Color.fromARGB(255, 24, 107, 233),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: _showMoreOptions,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        child: SizedBox(
          height: screenHeight, // Constrain height to the screen
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const SizedBox(height: 50),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [
                                  Colors.blue,
                                  Colors.purple,
                                  Colors.pink,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ).createShader(bounds),
                              child: Text(
                                formattedDate,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 40),
                          ],
                        ),
                        const SizedBox(height: 20),
                        CircleAvatar(
                          radius: screenWidth * 0.12,
                          backgroundColor: Colors.grey[300],
                          backgroundImage:
                              profilePicUrl != null && profilePicUrl!.isNotEmpty
                                  ? NetworkImage(profilePicUrl!)
                                  : null,
                          child: profilePicUrl == null || profilePicUrl!.isEmpty
                              ? const Icon(Icons.person, size: 40)
                              : null,
                        ),
                        const SizedBox(height: 15),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [
                              Colors.blue,
                              Colors.purple,
                              Colors.pink,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ).createShader(bounds),
                          child: Text(
                            "Welcome, $name",
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: _showAttendanceOptions,
                          icon: const Icon(Icons.face, size: 28),
                          label: const Text(
                            "Mark Attendance",
                            style: TextStyle(fontSize: 20),
                          ),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 24,
                            ),
                            backgroundColor: Colors.blue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(50),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        distanceFromOffice == null
                            ? const CircularProgressIndicator()
                            : Text(
                                "You are ${distanceFromOffice!.toStringAsFixed(2)} meters away from your office.",
                                style: const TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey,
                                ),
                              ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildInfoTile(checkInTime, "Check In"),
                          _buildInfoTile(checkOutTime, "Check Out"),
                          _buildInfoTile(hoursWorked, "Hours Worked"),
                        ],
                      ),
              ),
              const SizedBox(height: 20), // Add spacing at the bottom
            ],
          ),
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          const BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart), label: 'Status'),
          const BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month), label: 'Monthly View'),
          BottomNavigationBarItem(
            icon: CircleAvatar(
              radius: 12,
              backgroundColor: Colors.grey[300],
              backgroundImage:
                  profilePicUrl != null && profilePicUrl!.isNotEmpty
                      ? NetworkImage(profilePicUrl!)
                      : null,
              child: profilePicUrl == null || profilePicUrl!.isEmpty
                  ? const Icon(Icons.person, size: 16, color: Colors.grey)
                  : null,
            ),
            label: 'Account',
          ),
        ],
        onTap: (index) {
          if (index == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => Viewprofile(employeeId: '$employeeId'),
              ),
            );
          }
          if (index == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const Statusemployee()),
            );
          }
          if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const MonthlyStatus()),
            );
          }
        },
        selectedItemColor: Colors.blue,
        unselectedItemColor: const Color.fromARGB(255, 189, 181, 12),
      ),
      backgroundColor: Colors.blue.shade50,
    );
  }

  Future<void> _refreshData() async {
    await Future.delayed(const Duration(seconds: 2)); // Simulate API call

    setState(() {
      formattedDate = DateFormat('dd/MM/yyyy hh:mm a').format(DateTime.now());
    });

    _startDateTimeUpdater();
    loadUserData();
    initializeCamera();
    getCurrentShiftStatus();
    fetchAttendance();

    await loadOfficeLocation().then((_) {
      _isWithinGeofence(); // Call geofence check only after the office location is loaded
      _loadCheckInStatus();
    });
  }

  Widget _buildInfoTile(String value, String label) {
    return Column(
      children: [
        ShaderMask(
          shaderCallback: (bounds) => const LinearGradient(
            colors: [
              Colors.blue,
              Colors.purple,
              Colors.pink,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ).createShader(bounds),
          child: Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(fontSize: 16, color: Colors.grey),
        ),
      ],
    );
  }
}
