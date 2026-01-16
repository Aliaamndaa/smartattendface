import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ViewSchedule extends StatefulWidget {
  final String course;
  final String year;
  final String email;

  const ViewSchedule({
    super.key,
    required this.course,
    required this.year,
    required this.email,
  });

  @override
  _ViewScheduleState createState() => _ViewScheduleState();
}

class _ViewScheduleState extends State<ViewSchedule> {
  List<dynamic> classDetails = [];
  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchClassSchedule();
  }

  // Show SnackBar
  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Fetch user email
  Future<String?> _getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_email');
  }

  // Fetch class schedule
  Future<void> _fetchClassSchedule() async {
    try {
      String? userEmail = await _getUserEmail();
      if (userEmail == null || userEmail.isEmpty) {
        _showSnackBar("User email not found.");
        return;
      }

      final response = await http.post(
        Uri.parse('http://10.131.75.103/get_student_schedule.php'),
        headers: {
          'Content-Type': 'application/json', // Use 'application/json'
        },
        body: jsonEncode({'email': userEmail.trim()}), // Send JSON encoded data
      );

      print('Response Status: ${response.statusCode}');
      print('Response Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success']) {
          setState(() {
            classDetails = data['schedule'] ?? [];
            print('Class Details: $classDetails');
            isLoading = false;
          });
        } else {
          _showSnackBar(data['message'] ?? "No classes found.");
        }
      } else {
        _showSnackBar("Failed to load data. Status code: ${response.statusCode}");
      }
    } catch (e) {
      _showSnackBar("Error: $e");
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.course} - ${widget.year}',
          style: TextStyle(
            color: Colors.white,
          ),
        ),
        backgroundColor: Color(0xFF10375C),
        iconTheme: IconThemeData(
          color: Colors.white, // Set the back arrow to white
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            isLoading
                ? Center(child: CircularProgressIndicator())
                : errorMessage.isNotEmpty
                ? Center(child: Text(errorMessage, style: TextStyle(color: Colors.red)))
                : const SizedBox.shrink(),

            const SizedBox(height: 16),

            // Class Schedule - Subject Info
            if (classDetails.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: classDetails.length,
                  itemBuilder: (context, index) {
                    var classInfo = classDetails[index];
                    return Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Card(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 4,
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Subject Name
                              Text(
                                "Subject: ${classInfo['subject_name'] ?? 'N/A'}",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                              SizedBox(height: 6),

                              // Class Lecturer
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Lecturer: ${classInfo['lecturer_name'] ?? 'N/A'}",
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.blue[800],
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 6),

                              // Class Day, Time, and Venue
                              Text(
                                "Day: ${classInfo['day'] ?? 'N/A'}",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.black,
                                ),
                              ),
                              Text(
                                "Time: ${classInfo['time'] ?? 'N/A'}",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.black,
                                ),
                              ),
                              Text(
                                "Venue: ${classInfo['venue'] ?? 'N/A'}",
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.black,
                                ),
                              ),
                              SizedBox(height: 6),
                              Divider(color: Colors.grey[300]),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              )
            else
              Center(child: Text("No class schedule found.")),
          ],
        ),
      ),
    );
  }
}
