import 'package:flutter/material.dart';
import 'package:smartattendface/screens/schedule/ClassSchedule.dart'; // Import ClassSchedule
import 'AttendanceRecord.dart';
import 'LoginPage.dart';
import 'StudentDetail.dart';
import 'SubjectRegistration.dart';
import 'takeAttendance.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class HomeScreen extends StatefulWidget {
  final String email; // Accept email as a parameter

  const HomeScreen({Key? key, required this.email}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  void takeAttendance() async {
    try {
      final response = await http.get(Uri.parse('http://10.0.2.2:5000/start_recognition')); // Update with your Flask server IP

      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          print("Attendance recorded for: ${data['recognized_student']}");
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('Attendance Taken'),
              content: Text('Recognized Student: ${data['recognized_student']}'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text('OK'),
                ),
              ],
            ),
          );
        } else {
          print("Error: ${data['message']}");
        }
      } else {
        print("Failed to connect to face recognition service.");
      }
    } catch (e) {
      print("Error: $e");
    }
  }

  // Function to stream MJPEG from Flask server
  Widget _buildVideoFeed() {
    return Container(
      height: 300,
      child: Image.network(
        'http://10.0.2.2:5000/video_feed', // MJPEG stream URL from Flask server
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }
          return Center(child: CircularProgressIndicator());
        },
        errorBuilder: (context, error, stackTrace) {
          return Center(child: Text("Failed to load video feed"));
        },
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFF10375C), // Set background color to blue
      appBar: AppBar(
        title: const Text(
          "Welcome to Attendface",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Color(0xFF10375C),
        iconTheme: IconThemeData(
          color: Colors.white, // Set the back arrow to white
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white), // Set icon color to white
            onPressed: () {
              // Navigate to Sign In screen when user logs out
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: GridView(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.3, // Adjusts button height and width
                ),
                children: [
                  buildHomeButton(Icons.person, "Student Details", () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => StudentDetailsScreen(email: widget.email),
                      ),
                    );
                  }),
                  buildHomeButton(Icons.app_registration, "Subject Registration", () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SubjectRegistration()),
                    );
                  }),
                  buildHomeButton(Icons.schedule, "Class Schedule", () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => ClassSchedule()),
                    );
                  }),
                  buildHomeButton(Icons.list_alt, "Attendance Records", () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => AttendanceRecords()),
                    );
                  }),
                ],
              ),
            ),
          ),
          // BEGIN: Added Face-Scan Button
          Padding(
            padding: const EdgeInsets.only(bottom: 340.0),
            child: Center(
              child: ElevatedButton(
                onPressed: takeAttendance,
                style: ElevatedButton.styleFrom(
                  foregroundColor: Color(0xFF10375C),
                  backgroundColor: Colors.white, // Set button background to white
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16), // Rounded corners
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16), // Adjust padding
                  minimumSize: Size(200, 140), // Set minimum width (200) and height (140)
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center, // Center vertically
                  children: [
                    Icon(Icons.face, color: Color(0xFF10375C), size: 33),
                    const SizedBox(height: 8), // Adjust space between icon and text
                    Text(
                      "Take Attendance",
                      style: TextStyle(
                        color: Color(0xFF10375C), // Dark blue text
                        fontWeight: FontWeight.bold,
                        fontSize: 17, // Match the font size with grid buttons
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
          // END: Added Face-Scan Button
        ],
      ),
    );
  }

  Widget buildHomeButton(IconData icon, String label, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white, // Set button background to white
        borderRadius: BorderRadius.circular(16), // Rounded corners
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          foregroundColor: Color(0xFF10375C),
          backgroundColor: Colors.white, // Set text/icon color to dark blue
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16), // Rounded corners
          ),
          padding: const EdgeInsets.all(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 35, color: Color(0xFF10375C)), // Dark blue icon
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 17,
                color: Color(0xFF10375C), // Dark blue text
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
