import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'config.dart';

class AttendancePage extends StatefulWidget {
  final String title;
  final int courseId;

  const AttendancePage({
    super.key,
    required this.title,
    required this.courseId,
  });

  @override
  AttendancePageState createState() => AttendancePageState();
}

class AttendancePageState extends State<AttendancePage> {
  final TextEditingController idController = TextEditingController();
  final TextEditingController nameController = TextEditingController();

  DateTime? selectedDate;
  DateTime? filterDate;

  List<Map<String, dynamic>> students = [];
  List<Map<String, dynamic>> attendanceRecords = [];

  Future<void> loadStudents() async {
    final res = await http.get(
      Uri.parse("${Config.baseUrl}/students?course_id=${widget.courseId}"),
    );

    final data = jsonDecode(res.body);
    if (!mounted) return;

    setState(() {
      students = List<Map<String, dynamic>>.from(data).map((s) {
        s["status"] ??= "None";
        return s;
      }).toList();
    });
  }

  Future<void> loadAttendance() async {
    final uri = filterDate == null
        ? Uri.parse("${Config.baseUrl}/attendance?course_id=${widget.courseId}")
        : Uri.parse(
      "${Config.baseUrl}/attendance?course_id=${widget.courseId}&date=${filterDate!.toIso8601String().substring(0, 10)}",
    );

    final res = await http.get(uri);
    final data = jsonDecode(res.body);
    if (!mounted) return;

    setState(() {
      attendanceRecords = List<Map<String, dynamic>>.from(data);
    });
  }

  @override
  void initState() {
    super.initState();
    loadAttendance();
    loadStudents();
  }

  Future<void> addStudent() async {
    if (idController.text.isEmpty || nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Fill all fields")),
      );
      return;
    }

    await http.post(
      Uri.parse("${Config.baseUrl}/students"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "student_id": idController.text,
        "name": nameController.text,
        "course_id": widget.courseId,
      }),
    );

    if (!mounted) return;

    idController.clear();
    nameController.clear();
    loadStudents();
  }

  Future<void> deleteStudent(int studentDbId) async {
    await http.delete(
      Uri.parse("${Config.baseUrl}/students"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"student_id": studentDbId}),
    );

    if (!mounted) return;
    loadStudents();
  }

  Future<void> saveAttendance() async {
    if (selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a date first")),
      );
      return;
    }

    for (var s in students) {
      if (s["status"] == "None") continue;

      await http.post(
        Uri.parse("${Config.baseUrl}/attendance"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "student_id": s["id"],
          "course_id": widget.courseId,
          "date": selectedDate!.toIso8601String().substring(0, 10),
          "status": s["status"],
        }),
      );
    }

    await loadAttendance();
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Attendance saved successfully")),
    );
  }

  void setStatus(int index, String status) {
    setState(() {
      students[index]["status"] = status;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[900],
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.blueGrey[700],
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ElevatedButton(
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime(2023),
                    lastDate: DateTime(2100),
                    initialDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() {
                      selectedDate = picked;
                      filterDate = picked;
                    });
                    loadAttendance();
                  }
                },
                child: Text(
                  selectedDate == null
                      ? "Select Attendance Date"
                      : "Date: ${selectedDate!.toString().substring(0, 10)}",
                ),
              ),

              const SizedBox(height: 30),

              TextField(
                controller: idController,
                decoration: const InputDecoration(labelText: "Student ID"),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: "Student Name"),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: addStudent,
                child: const Text("Add Student"),
              ),

              const SizedBox(height: 30),

              /// ✅ FIRST TABLE — horizontal scroll KEPT
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: 900,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text("ID")),
                      DataColumn(label: Text("Name")),
                      DataColumn(label: Text("Absent")),
                      DataColumn(label: Text("Present")),
                      DataColumn(label: Text("Delete")),
                    ],
                    rows: students.map((s) {
                      final index = students.indexOf(s);
                      return DataRow(
                        cells: [
                          DataCell(Text(s["student_id"])),
                          DataCell(Text(s["name"])),
                          DataCell(
                            Checkbox(
                              value: s["status"] == "Absent",
                              onChanged: (_) =>
                                  setStatus(index, "Absent"),
                            ),
                          ),
                          DataCell(
                            Checkbox(
                              value: s["status"] == "Present",
                              onChanged: (_) =>
                                  setStatus(index, "Present"),
                            ),
                          ),
                          DataCell(
                            IconButton(
                              icon: const Icon(Icons.delete,
                                  color: Colors.red),
                              onPressed: () => deleteStudent(
                                  int.parse(s["id"].toString())),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              ElevatedButton(
                onPressed: saveAttendance,
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green),
                child: const Text("Save Attendance"),
              ),

              const SizedBox(height: 30),

              const Text(
                "Saved Attendance",
                style: TextStyle(fontSize: 20, color: Colors.tealAccent),
              ),

              /// ✅ SECOND TABLE — horizontal scroll REMOVED
              DataTable(
                columns: const [
                  DataColumn(label: Text("Student")),
                  DataColumn(label: Text("Date")),
                  DataColumn(label: Text("Status")),
                ],
                rows: attendanceRecords.map((a) {
                  return DataRow(
                    cells: [
                      DataCell(Text(a["name"])),
                      DataCell(Text(a["date"])),
                      DataCell(Text(a["status"])),
                    ],
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}