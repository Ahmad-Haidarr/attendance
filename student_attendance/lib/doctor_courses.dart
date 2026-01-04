import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'login.dart';
import 'attendance.dart';
import 'config.dart';

class DoctorCoursesPage extends StatefulWidget {
  final int doctorId;

  const DoctorCoursesPage({super.key, required this.doctorId});

  @override
  State<DoctorCoursesPage> createState() => _DoctorCoursesPageState();
}

class _DoctorCoursesPageState extends State<DoctorCoursesPage> {
  List courses = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadCourses();
  }

  Future<void> loadCourses() async {
    final response = await http.get(
      Uri.parse(
        "${Config.baseUrl}/doctor_courses?doctor_id=${widget.doctorId}",
      ),
    );

    setState(() {
      courses = json.decode(response.body);
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[900],
      appBar: AppBar(
        title: const Text("My Courses"),
        backgroundColor: Colors.blueGrey[700],
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: "Sign Out",
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
                    (route) => false,
              );
            },
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: courses.length,
        itemBuilder: (context, index) {
          return Card(
            color: Colors.blueGrey[800],
            child: ListTile(
              title: Text(
                courses[index]["name"],
                style: const TextStyle(color: Colors.white),
              ),
              trailing: const Icon(
                Icons.arrow_forward,
                color: Colors.tealAccent,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AttendancePage(
                      title: courses[index]["name"],
                      courseId: int.parse(
                        courses[index]["id"].toString(),
                      ),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}