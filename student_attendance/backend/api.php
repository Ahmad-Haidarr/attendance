<?php
header("Content-Type: application/json");
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Headers: Content-Type");
header("Access-Control-Allow-Methods: GET, POST, DELETE, OPTIONS");

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    exit;
}

$conn = mysqli_connect("localhost", "root", "", "attendance_system");
if (!$conn) {
    echo json_encode(["success" => false, "error" => "DB connection failed"]);
    exit;
}

$method = $_SERVER['REQUEST_METHOD'];
$path = trim($_SERVER['PATH_INFO'] ?? "", "/");

function jsonInput() {
    $data = json_decode(file_get_contents("php://input"), true);
    return $data ?: [];
}


if ($method === "POST" && $path === "login") {
    $data = jsonInput();
    $email = $data['email'] ?? "";
    $password = $data['password'] ?? "";

    $stmt = mysqli_prepare(
        $conn,
        "SELECT id, role FROM users WHERE email=? AND password=?"
    );
    mysqli_stmt_bind_param($stmt, "ss", $email, $password);
    mysqli_stmt_execute($stmt);
    $res = mysqli_stmt_get_result($stmt);

    if ($row = mysqli_fetch_assoc($res)) {
        echo json_encode([
            "success" => true,
            "user_id" => $row['id'],
            "role" => $row['role']
        ]);
    } else {
        echo json_encode(["success" => false]);
    }
    exit;
}


if ($method === "GET" && $path === "doctors") {
    $r = mysqli_query($conn, "SELECT id, email FROM users WHERE role='doctor'");
    echo json_encode(mysqli_fetch_all($r, MYSQLI_ASSOC));
    exit;
}

if ($method === "POST" && $path === "doctors") {
    $data = jsonInput();
    $email = mysqli_real_escape_string($conn, $data['email']);
    $password = mysqli_real_escape_string($conn, $data['password']);

    mysqli_query(
        $conn,
        "INSERT INTO users (email, password, role)
         VALUES ('$email', '$password', 'doctor')"
    );
    echo json_encode(["success" => true]);
    exit;
}

if ($method === "DELETE" && $path === "doctors") {
    $data = jsonInput();
    $id = intval($data['doctor_id']);
    mysqli_query($conn, "DELETE FROM users WHERE id=$id AND role='doctor'");
    echo json_encode(["success" => true]);
    exit;
}


if ($method === "GET" && $path === "majors") {
    $r = mysqli_query($conn, "SELECT * FROM majors");
    echo json_encode(mysqli_fetch_all($r, MYSQLI_ASSOC));
    exit;
}

if ($method === "POST" && $path === "majors") {
    $data = jsonInput();
    $name = mysqli_real_escape_string($conn, $data['name']);
    mysqli_query($conn, "INSERT INTO majors (name) VALUES ('$name')");
    echo json_encode(["success" => true]);
    exit;
}

if ($method === "DELETE" && $path === "majors") {
    $data = jsonInput();
    $id = intval($data['major_id']);
    mysqli_query($conn, "DELETE FROM majors WHERE id=$id");
    echo json_encode(["success" => true]);
    exit;
}


if ($method === "GET" && $path === "courses") {
    $r = mysqli_query($conn, "SELECT * FROM courses");
    echo json_encode(mysqli_fetch_all($r, MYSQLI_ASSOC));
    exit;
}

if ($method === "POST" && $path === "courses") {
    $data = jsonInput();
    $name = mysqli_real_escape_string($conn, $data['name']);
    $major_id = intval($data['major_id']);

    mysqli_query(
        $conn,
        "INSERT INTO courses (name, major_id)
         VALUES ('$name', $major_id)"
    );
    echo json_encode(["success" => true]);
    exit;
}

if ($method === "DELETE" && $path === "courses") {
    $data = jsonInput();
    $id = intval($data['course_id']);
    mysqli_query($conn, "DELETE FROM courses WHERE id=$id");
    echo json_encode(["success" => true]);
    exit;
}

if ($method === "POST" && $path === "assign_course") {
    $data = jsonInput();
    $doctor_id = intval($data['doctor_id']);
    $course_id = intval($data['course_id']);

    mysqli_query(
        $conn,
        "INSERT IGNORE INTO doctor_courses (doctor_id, course_id)
         VALUES ($doctor_id, $course_id)"
    );
    echo json_encode(["success" => true]);
    exit;
}

if ($method === "GET" && $path === "doctor_courses") {
    $doctor_id = intval($_GET['doctor_id']);

    $q = "
        SELECT c.id, c.name
        FROM courses c
        JOIN doctor_courses dc ON c.id = dc.course_id
        WHERE dc.doctor_id = $doctor_id
    ";
    $r = mysqli_query($conn, $q);
    echo json_encode(mysqli_fetch_all($r, MYSQLI_ASSOC));
    exit;
}

if ($method === "GET" && $path === "students") {
    $course_id = intval($_GET['course_id']);

    $q = "
        SELECT s.id, s.student_id, s.name
        FROM students s
        JOIN student_courses sc ON s.id = sc.student_id
        WHERE sc.course_id = $course_id
        ORDER BY s.name
    ";
    $r = mysqli_query($conn, $q);

    $data = [];
    while ($row = mysqli_fetch_assoc($r)) {
        $row['status'] = "None";
        $data[] = $row;
    }

    echo json_encode($data);
    exit;
}

if ($method === "POST" && $path === "students") {
    $data = jsonInput();
    $student_id = mysqli_real_escape_string($conn, $data['student_id']);
    $name = mysqli_real_escape_string($conn, $data['name']);
    $course_id = intval($data['course_id']);

    mysqli_query(
        $conn,
        "INSERT INTO students (student_id, name)
         VALUES ('$student_id', '$name')"
    );
    $sid = mysqli_insert_id($conn);

    mysqli_query(
        $conn,
        "INSERT IGNORE INTO student_courses (student_id, course_id)
         VALUES ($sid, $course_id)"
    );

    echo json_encode(["success" => true]);
    exit;
}

if ($method === "DELETE" && $path === "students") {
    $data = jsonInput();
    $id = intval($data['student_id']);
    mysqli_query($conn, "DELETE FROM students WHERE id=$id");
    echo json_encode(["success" => true]);
    exit;
}


if ($method === "POST" && $path === "attendance") {
    $data = jsonInput();
    $student_id = intval($data['student_id']);
    $course_id  = intval($data['course_id']);
    $date       = mysqli_real_escape_string($conn, $data['date']);
    $status     = mysqli_real_escape_string($conn, $data['status']);

    if (!in_array($status, ["Present", "Absent"])) {
        echo json_encode(["success" => false, "error" => "Invalid status"]);
        exit;
    }

    mysqli_query(
        $conn,
        "INSERT INTO attendance (student_id, course_id, date, status)
         VALUES ($student_id, $course_id, '$date', '$status')
         ON DUPLICATE KEY UPDATE status='$status'"
    );

    echo json_encode(["success" => true]);
    exit;
}

if ($method === "GET" && $path === "attendance") {
    $course_id = intval($_GET['course_id']);
    $date = $_GET['date'] ?? null;

    $dateFilter = "";
    if ($date) {
        $date = mysqli_real_escape_string($conn, $date);
        $dateFilter = "AND a.date = '$date'";
    }

    $q = "
        SELECT s.name, a.date, a.status
        FROM attendance a
        JOIN students s ON s.id = a.student_id
        WHERE a.course_id = $course_id
        $dateFilter
        ORDER BY a.date DESC, s.name
    ";
    $r = mysqli_query($conn, $q);
    echo json_encode(mysqli_fetch_all($r, MYSQLI_ASSOC));
    exit;
}

echo json_encode(["success" => false, "error" => "Invalid endpoint"]);