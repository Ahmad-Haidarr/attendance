import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';

class AdminPage extends StatefulWidget {
  const AdminPage({super.key});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  List<Map<String, dynamic>> doctors = [];
  List<Map<String, dynamic>> majors = [];
  List<Map<String, dynamic>> courses = [];

  final doctorEmailController = TextEditingController();
  final doctorPasswordController = TextEditingController();

  final majorNameController = TextEditingController();

  final courseNameController = TextEditingController();
  final courseMajorIdController = TextEditingController();

  int? doctorToDelete;
  int? majorToDelete;
  int? courseToDelete;

  int? selectedDoctor;
  int? selectedCourse;

  // ------ LOAD DATA ----
  Future<void> loadData() async {
    try {
      final d = await http.get(Uri.parse("${Config.baseUrl}/doctors"));
      final m = await http.get(Uri.parse("${Config.baseUrl}/majors"));
      final c = await http.get(Uri.parse("${Config.baseUrl}/courses"));

      setState(() {
        doctors = List<Map<String, dynamic>>.from(jsonDecode(d.body));
        majors = List<Map<String, dynamic>>.from(jsonDecode(m.body));
        courses = List<Map<String, dynamic>>.from(jsonDecode(c.body));

        if (!doctors.any((d) => d['id'] == doctorToDelete)) doctorToDelete = null;
        if (!majors.any((m) => m['id'] == majorToDelete)) majorToDelete = null;
        if (!courses.any((c) => c['id'] == courseToDelete)) courseToDelete = null;
      });
    } catch (e) {
      debugPrint("Error loading data: $e");
    }
  }

  // ---------------- DOCTORS ----------------
  Future<void> addDoctor() async {
    await http.post(
      Uri.parse("${Config.baseUrl}/doctors"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "email": doctorEmailController.text,
        "password": doctorPasswordController.text,
      }),
    );
    doctorEmailController.clear();
    doctorPasswordController.clear();
    loadData();
  }

  Future<void> deleteDoctor() async {
    if (doctorToDelete == null) return;

    await http.delete(
      Uri.parse("${Config.baseUrl}/doctors"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"doctor_id": doctorToDelete}),
    );

    setState(() => doctorToDelete = null);
    loadData();
  }

  // ---------------- MAJORS ----------------
  Future<void> addMajor() async {
    await http.post(
      Uri.parse("${Config.baseUrl}/majors"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"name": majorNameController.text}),
    );
    majorNameController.clear();
    loadData();
  }

  Future<void> deleteMajor() async {
    if (majorToDelete == null) return;

    await http.delete(
      Uri.parse("${Config.baseUrl}/majors"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"major_id": majorToDelete}),
    );

    setState(() => majorToDelete = null);
    loadData();
  }

  // ------ COURSES ---
  Future<void> addCourse() async {
    await http.post(
      Uri.parse("${Config.baseUrl}/courses"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "name": courseNameController.text,
        "major_id": int.parse(courseMajorIdController.text),
      }),
    );
    courseNameController.clear();
    courseMajorIdController.clear();
    loadData();
  }

  Future<void> deleteCourse() async {
    if (courseToDelete == null) return;

    await http.delete(
      Uri.parse("${Config.baseUrl}/courses"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"course_id": courseToDelete}),
    );

    setState(() => courseToDelete = null);
    loadData();
  }

  // --- ASSIGN COURSE ----
  Future<void> assignCourse() async {
    if (selectedDoctor == null || selectedCourse == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select both a doctor and a course")),
      );
      return;
    }

    try {
      final response = await http.post(
        Uri.parse("${Config.baseUrl}/assign_course"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "doctor_id": selectedDoctor,
          "course_id": selectedCourse,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Course assigned successfully")),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to assign course: ${response.body}")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: $e")),
      );
    }

    setState(() {
      selectedDoctor = null;
      selectedCourse = null;
    });
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    doctorEmailController.dispose();
    doctorPasswordController.dispose();
    majorNameController.dispose();
    courseNameController.dispose();
    courseMajorIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[900],
      appBar: AppBar(
        title: const Text("Admin Panel"),
        backgroundColor: Colors.blueGrey[700],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ===== DOCTORS ==
            const Text("Doctors", style: TextStyle(color: Colors.white, fontSize: 18)),
            TextField(
              controller: doctorEmailController,
              decoration: const InputDecoration(labelText: "Email"),
            ),
            TextField(
              controller: doctorPasswordController,
              decoration: const InputDecoration(labelText: "Password"),
            ),
            DropdownButton<int>(
              value: doctorToDelete,
              hint: const Text("Select Doctor to Delete", style: TextStyle(color: Colors.white)),
              dropdownColor: Colors.blueGrey[800],
              items: doctors.map((d) {
                return DropdownMenuItem(
                  value: int.parse(d['id'].toString()),
                  child: Text(d['email'], style: const TextStyle(color: Colors.white)),
                );
              }).toList(),
              onChanged: (v) => setState(() => doctorToDelete = v),
            ),
            Row(
              children: [
                ElevatedButton(onPressed: addDoctor, child: const Text("Add Doctor")),
                const SizedBox(width: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: deleteDoctor,
                  child: const Text("Delete Doctor"),
                ),
              ],
            ),
            const Divider(),

            // ==== MAJORS ==
            const Text("Majors", style: TextStyle(color: Colors.white, fontSize: 18)),
            TextField(
              controller: majorNameController,
              decoration: const InputDecoration(labelText: "Major Name"),
            ),
            DropdownButton<int>(
              value: majorToDelete,
              hint: const Text("Select Major to Delete", style: TextStyle(color: Colors.white)),
              dropdownColor: Colors.blueGrey[800],
              items: majors.map((m) {
                return DropdownMenuItem(
                  value: int.parse(m['id'].toString()),
                  child: Text(m['name'], style: const TextStyle(color: Colors.white)),
                );
              }).toList(),
              onChanged: (v) => setState(() => majorToDelete = v),
            ),
            Row(
              children: [
                ElevatedButton(onPressed: addMajor, child: const Text("Add Major")),
                const SizedBox(width: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: deleteMajor,
                  child: const Text("Delete Major"),
                ),
              ],
            ),
            const Divider(),

            // ===== COURSES ========
            const Text("Courses", style: TextStyle(color: Colors.white, fontSize: 18)),
            TextField(
              controller: courseNameController,
              decoration: const InputDecoration(labelText: "Course Name"),
            ),
            TextField(
              controller: courseMajorIdController,
              decoration: const InputDecoration(labelText: "Major ID"),
            ),
            DropdownButton<int>(
              value: courseToDelete,
              hint: const Text("Select Course to Delete", style: TextStyle(color: Colors.white)),
              dropdownColor: Colors.blueGrey[800],
              items: courses.map((c) {
                return DropdownMenuItem(
                  value: int.parse(c['id'].toString()),
                  child: Text(c['name'], style: const TextStyle(color: Colors.white)),
                );
              }).toList(),
              onChanged: (v) => setState(() => courseToDelete = v),
            ),
            Row(
              children: [
                ElevatedButton(onPressed: addCourse, child: const Text("Add Course")),
                const SizedBox(width: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: deleteCourse,
                  child: const Text("Delete Course"),
                ),
              ],
            ),
            const Divider(),

            // ====== ASSIGN COURSE=======
            const Text("Assign Course to Doctor", style: TextStyle(color: Colors.white)),
            DropdownButton<int>(
              value: selectedDoctor,
              hint: const Text("Select Doctor", style: TextStyle(color: Colors.white)),
              dropdownColor: Colors.blueGrey[800],
              items: doctors.map((d) {
                return DropdownMenuItem(
                  value: int.parse(d['id'].toString()),
                  child: Text(d['email'], style: const TextStyle(color: Colors.white)),
                );
              }).toList(),
              onChanged: (v) => setState(() => selectedDoctor = v),
            ),
            DropdownButton<int>(
              value: selectedCourse,
              hint: const Text("Select Course", style: TextStyle(color: Colors.white)),
              dropdownColor: Colors.blueGrey[800],
              items: courses.map((c) {
                return DropdownMenuItem(
                  value: int.parse(c['id'].toString()),
                  child: Text(c['name'], style: const TextStyle(color: Colors.white)),
                );
              }).toList(),
              onChanged: (v) => setState(() => selectedCourse = v),
            ),
            ElevatedButton(
              onPressed: assignCourse,
              child: const Text("Assign Course"),
            ),
          ],
        ),
      ),
    );
  }
}
