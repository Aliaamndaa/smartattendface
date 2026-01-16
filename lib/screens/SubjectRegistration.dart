import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class SubjectRegistration extends StatefulWidget {
  @override
  _SubjectRegistrationState createState() => _SubjectRegistrationState();
}

class _SubjectRegistrationState extends State<SubjectRegistration> {
  final List<String> semesters = ["Semester 1", "Semester 2"];
  String? selectedSemester;
  String? userYear;
  String? fullName;
  String? matricNumber;
  String? courseName;  // Added courseName variable
  List<Map<String, dynamic>> availableSubjects = [];
  List<String> selectedSubjects = [];
  bool isLoadingSubjects = false;

  final String _getStudentDetailsUrl = 'http://172.20.10.4/get_student_details.php';
  final String _getAvailableSubjectsUrl = 'http://172.20.10.4/get_available_subject.php';
  final String _saveSelectedSubjectsUrl = 'http://172.20.10.4/save_selected_subject.php';

  @override
  void initState() {
    super.initState();
    _loadStudentData();
    _loadRegisteredSubjects();  // Load registered subjects after student data is fetched
  }

  Future<String?> _getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    String? email = prefs.getString('user_email');
    return email;
  }

  Future<void> _loadStudentData() async {
    try {
      String? userEmail = await _getUserEmail();
      if (userEmail == null) {
        _showSnackBar("User email not found in SharedPreferences.");
        return;
      }

      final response = await http.post(Uri.parse(_getStudentDetailsUrl), body: {
        'email': userEmail.trim(),
      });

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success']) {
          setState(() {
            fullName = data['data']['fullName'];
            matricNumber = data['data']['matricNumber'];
            userYear = data['data']['year'];
            courseName = data['data']['course'];  // Assuming 'course' is returned from the backend
          });
        } else {
          _showSnackBar("Error: ${data['message']}");
        }
      } else {
        _showSnackBar("Failed to load student details.");
      }
    } catch (e) {
      _showSnackBar("An error occurred: $e");
    }
  }

  Future<void> _loadRegisteredSubjects() async {
    try {
      // Fetch the user's email
      String? userEmail = await _getUserEmail();
      if (userEmail == null) {
        _showSnackBar("User email not found.");
        return;
      }

      // Send the request to the server to get registered subjects
      final response = await http.post(
        Uri.parse('http://172.20.10.4/get_registered_subjects.php'),
        body: {
          'email': userEmail.trim(),
        },
      );

      // Handle the response from the server
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success']) {
          // Update the list of available subjects
          setState(() {
            availableSubjects = availableSubjects.map((subject) {
              // If the subject is in the list of registered subjects, mark it as registered
              bool isRegistered = data['data'].contains(subject['subject']);
              return {
                ...subject,
                'isRegistered': isRegistered,
                'isSelected': isRegistered,  // If already registered, it should be selected
                'isDisabled': isRegistered,  // Disable the subject if already registered
              };
            }).toList();
          });
        } else {
          _showSnackBar("Error: ${data['message']}");
        }
      } else {
        _showSnackBar("Failed to fetch registered subjects.");
      }
    } catch (e) {
      _showSnackBar("An error occurred while loading registered subjects: $e");
    }
  }

  Future<void> _loadAvailableSubjects() async {
    setState(() {
      isLoadingSubjects = true;
    });

    try {
      String yearToSend = '';
      if (userYear == 'Year 1') yearToSend = '1';
      else if (userYear == 'Year 2') yearToSend = '2';
      else if (userYear == 'Year 3') yearToSend = '3';

      String semesterToSend = '';
      if (selectedSemester == 'Semester 1') {
        semesterToSend = 'sem 1';
      } else if (selectedSemester == 'Semester 2') {
        semesterToSend = 'sem 2';
      }

      if (courseName == null || courseName!.isEmpty) {
        _showSnackBar("Programme (course) is not loaded.");
        return;
      }

      final response = await http.post(
        Uri.parse(_getAvailableSubjectsUrl),
        body: {
          'year': yearToSend,
          'programme': courseName!,
          'semester': semesterToSend,
        },
      );

      // Error handling for invalid JSON response
      if (response.statusCode == 200) {
        try {
          final data = jsonDecode(response.body);
          if (data['success']) {
            setState(() {
              availableSubjects = List<Map<String, dynamic>>.from(data['data']).map((subject) {
                bool isAlreadyRegistered = subject['isRegistered'] ?? false;
                return {
                  ...subject,
                  'isSelected': false,
                  'isDisabled': isAlreadyRegistered,
                };
              }).toList();
            });
          } else {
            _showSnackBar("Error: ${data['message']}");
          }
        } catch (e) {
          _showSnackBar("Error: Invalid JSON response.");
        }
      } else {
        _showSnackBar("Failed to fetch available subjects.");
      }
    } catch (e) {
      _showSnackBar("An error occurred while loading subjects: $e");
    } finally {
      setState(() {
        isLoadingSubjects = false;
      });
    }
  }


  Future<void> _saveSelectedSubjects() async {
    try {
      String? userEmail = await _getUserEmail();
      if (userEmail == null) {
        _showSnackBar("User email not found.");
        return;
      }

      List<String> selectedSubjectNames = availableSubjects
          .where((subject) => subject['isSelected'] == true)
          .map((subject) => subject['subject'] as String)
          .toList();

      final body = jsonEncode({
        'email': userEmail,
        'selectedSubjects': selectedSubjectNames,
      });

      print('Sending to server: $body');

      final response = await http.post(
        Uri.parse(_saveSelectedSubjectsUrl),
        headers: {"Content-Type": "application/json"},
        body: body,
      );

      // Error handling for invalid JSON response
      if (response.statusCode == 200) {
        try {
          final data = jsonDecode(response.body);
          if (data['success']) {
            _showSnackBar(data['message']);
          } else {
            _showSnackBar("Failed to register subjects: ${data['message']}");
          }
        } catch (e) {
          _showSnackBar("Error: Invalid JSON response.");
        }
      } else {
        _showSnackBar("Failed to register subjects.");
      }
    } catch (e) {
      _showSnackBar("An error occurred: $e");
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color(0xFF10375C),
        title: Text(
          'Subject Registration',
          style: TextStyle(fontFamily: 'Roboto', fontWeight: FontWeight.bold, color: Colors.white),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Scrollbar(
          thumbVisibility: true,
          child: SingleChildScrollView(
            child: Column(
              children: [
                // Student Details Section
                Container(
                  width: MediaQuery.of(context).size.width * 0.9,
                  child: Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Full Name: ${fullName ?? 'Loading...'}",
                            style: TextStyle(fontSize: 16),
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Matric Number: ${matricNumber ?? 'Loading...'}",
                            style: TextStyle(fontSize: 16),
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Year: ${userYear ?? 'Loading...'}",
                            style: TextStyle(fontSize: 16),
                          ),
                          SizedBox(height: 8),
                          Text(
                            "Course: ${courseName ?? 'Loading...'}",
                            style: TextStyle(fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 20),

                // Semester Dropdown
                Container(
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.shade50,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 8,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: DropdownButton<String>(
                    hint: Text(
                      "Select Semester",
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.deepPurple.shade700,
                      ),
                    ),
                    value: selectedSemester,
                    onChanged: (value) {
                      setState(() {
                        selectedSemester = value;
                        _loadAvailableSubjects(); // Reload subjects when semester is selected
                      });
                    },
                    isExpanded: true,
                    icon: Icon(
                      Icons.arrow_drop_down,
                      color: Colors.deepPurple.shade700,
                    ),
                    items: ['Semester 1', 'Semester 2'].map((semester) {
                      return DropdownMenuItem(
                        value: semester,
                        child: Text(
                          semester,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.deepPurple.shade700,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                SizedBox(height: 20),

                // Available Subjects
                Text(
                  "Available Subjects:",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                ),
                Divider(),

                // List of subjects
                Container(
                  height: 400,
                  child: availableSubjects.isEmpty
                      ? Center(child: Text("No subjects available for the selected semester."))
                      : ListView.builder(
                    itemCount: availableSubjects.length,
                    itemBuilder: (context, index) {
                      final subject = availableSubjects[index];
                      return Card(
                        margin: EdgeInsets.symmetric(vertical: 8),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ListTile(
                          title: Text(
                            '${subject['subject']} - ${subject['LectName']}',
                            style: TextStyle(fontSize: 16),
                          ),
                          trailing: Checkbox(
                            value: subject['isSelected'] ?? false,
                            onChanged: subject['isDisabled'] == true ? null : (bool? value) {
                              setState(() {
                                subject['isSelected'] = value;
                              });
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),

                SizedBox(height: 40),

                // Register Button
                ElevatedButton(
                  onPressed: _saveSelectedSubjects,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color(0xFF10375C),
                    padding: EdgeInsets.symmetric(vertical: 16, horizontal: 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Register Subjects',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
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
