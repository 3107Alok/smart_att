import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/student.dart';
import '../models/attendance.dart';
import '../services/firebase_service.dart';
import '../services/ml_service.dart';

class RecognitionController extends ChangeNotifier {
  final MLService _mlService = MLService();
  final FirebaseService _firebaseService = FirebaseService();

  List<Student> _students = [];
  List<Student> get students => _students;

  int _todayAttendanceCount = 0;
  int get todayAttendanceCount => _todayAttendanceCount;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  // Local mock lists for mock mode persistence
  List<Attendance> _mockLogs = [];
  List<Attendance> get mockLogs => _mockLogs;

  final Set<String> _recentlyMarkedStudents = {};

  Future<void> initialize() async {
    await _mlService.initialize();
    _initMockData();
    await fetchStudents();
    await fetchTodayCount();
  }

  void _initMockData() {
    // Standard mockup logs
    _mockLogs = [
      Attendance(
        id: "att_mock_1",
        studentId: "mock_1",
        studentName: "Alok Singh",
        dateTime: DateTime.now().subtract(const Duration(hours: 2)),
        subject: "DBMS",
        branch: "CSE",
        timeSlot: "10:00 AM - 11:00 AM",
        semester: "Semester 5",
        section: "Section A",
      ),
      Attendance(
        id: "att_mock_2",
        studentId: "mock_1",
        studentName: "Alok Singh",
        dateTime: DateTime.now().subtract(const Duration(days: 1, hours: 1)),
        subject: "OS",
        branch: "CSE",
        timeSlot: "11:00 AM - 12:00 PM",
        semester: "Semester 5",
        section: "Section A",
      ),
      Attendance(
        id: "att_mock_3",
        studentId: "mock_1",
        studentName: "Alok Singh",
        dateTime: DateTime.now().subtract(const Duration(days: 2, hours: 3)),
        subject: "Java",
        branch: "CSE",
        timeSlot: "09:00 AM - 10:00 AM",
        semester: "Semester 5",
        section: "Section A",
      ),
      Attendance(
        id: "att_mock_4",
        studentId: "mock_2",
        studentName: "Chirag Chaudhary",
        dateTime: DateTime.now().subtract(const Duration(hours: 2)),
        subject: "DBMS",
        branch: "CS",
        timeSlot: "10:00 AM - 11:00 AM",
        semester: "Semester 5",
        section: "Section B",
      ),
      Attendance(
        id: "att_mock_5",
        studentId: "mock_2",
        studentName: "Chirag Chaudhary",
        dateTime: DateTime.now().subtract(const Duration(days: 2, hours: 3)),
        subject: "Java",
        branch: "CS",
        timeSlot: "09:00 AM - 10:00 AM",
        semester: "Semester 5",
        section: "Section B",
      ),
      Attendance(
        id: "att_mock_6",
        studentId: "mock_3",
        studentName: "Emma Johnson",
        dateTime: DateTime.now().subtract(const Duration(days: 3)),
        subject: "OS",
        branch: "CSIT",
        timeSlot: "11:00 AM - 12:00 PM",
        semester: "Semester 3",
        section: "Section A",
      ),
    ];
  }

  Future<void> fetchStudents() async {
    final fetched = await _firebaseService.getStudents();
    if (fetched.isEmpty) {
      // Load mock students if none exist (for local testing/mock mode)
      _students = [
        Student(
          id: "mock_1",
          name: "Alok Singh",
          rollNumber: "2100290120015",
          course: "CSE",
          semester: "Semester 5",
          section: "Section A",
          embedding: List.generate(128, (index) => 0.05),
          createdAt: DateTime.now().subtract(const Duration(days: 10)),
        ),
        Student(
          id: "mock_2",
          name: "Chirag Chaudhary",
          rollNumber: "2100290120028",
          course: "CS",
          semester: "Semester 5",
          section: "Section B",
          embedding: List.generate(128, (index) => -0.02),
          createdAt: DateTime.now().subtract(const Duration(days: 9)),
        ),
        Student(
          id: "mock_3",
          name: "Emma Johnson",
          rollNumber: "2100290120099",
          course: "CSIT",
          semester: "Semester 3",
          section: "Section A",
          embedding: List.generate(128, (index) => 0.08),
          createdAt: DateTime.now().subtract(const Duration(days: 8)),
        ),
      ];
    } else {
      _students = fetched;
    }
    notifyListeners();
  }

  Future<void> fetchTodayCount() async {
    final count = await _firebaseService.getTodayAttendanceCount();
    if (count == 0 && _students.isNotEmpty && _students.first.id.startsWith("mock")) {
      // Calculate from mock logs
      DateTime now = DateTime.now();
      _todayAttendanceCount = _mockLogs
          .where((log) =>
              log.dateTime.year == now.year &&
              log.dateTime.month == now.month &&
              log.dateTime.day == now.day)
          .map((log) => log.studentId)
          .toSet()
          .length;
    } else {
      _todayAttendanceCount = count;
    }
    notifyListeners();
  }

  Future<void> deleteStudent(String studentId) async {
    if (studentId.startsWith("mock")) {
      _students.removeWhere((s) => s.id == studentId);
      _mockLogs.removeWhere((log) => log.studentId == studentId);
    } else {
      await _firebaseService.deleteStudent(studentId);
    }
    await fetchStudents();
    await fetchTodayCount();
  }

  Future<void> updateStudent(Student student) async {
    if (student.id.startsWith("mock")) {
      final index = _students.indexWhere((s) => s.id == student.id);
      if (index != -1) {
        _students[index] = student;
      }
    } else {
      await _firebaseService.updateStudent(student);
    }
    await fetchStudents();
  }

  Future<List<Attendance>> getStudentAttendanceHistory(String studentId) async {
    if (studentId.startsWith("mock")) {
      return _mockLogs.where((log) => log.studentId == studentId).toList();
    } else {
      return await _firebaseService.getAttendanceForStudent(studentId);
    }
  }

  Future<List<Attendance>> getAttendanceLogs() async {
    if (_students.isNotEmpty && _students.first.id.startsWith("mock")) {
      return List.from(_mockLogs)..sort((a, b) => b.dateTime.compareTo(a.dateTime));
    } else {
      return await _firebaseService.getAttendanceLogs();
    }
  }

  Future<String?> registerStudent(String name, String rollNumber, String course, String semester, String section, File imageFile) async {
    _isBusy = true;
    notifyListeners();

    try {
      final inputImage = InputImage.fromFile(imageFile);
      final faces = await _mlService.detectFaces(inputImage);

      if (faces.isEmpty) return "No face detected in photo";
      if (faces.length > 1) return "Multiple faces detected";

      final List<double> embedding = await _mlService.getEmbedding(imageFile, faces.first);
      
      final student = Student(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: name,
        rollNumber: rollNumber,
        course: course,
        semester: semester,
        section: section,
        embedding: embedding,
        createdAt: DateTime.now(),
      );

      // Check if we are in mock mode (i.e. no Firebase/signed in user or students is mock-based)
      if (_students.isNotEmpty && _students.first.id.startsWith("mock")) {
        // Mock save
        _students.add(student);
      } else {
        await _firebaseService.registerStudent(student);
      }
      await fetchStudents();
      return null;
    } catch (e) {
      debugPrint('CONTROLLER REG ERROR: $e');
      return e.toString().replaceAll('Exception: ', '');
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<String?> markAttendance(File imageFile, String subject, String section, String semester, String timeSlot) async {
    _isBusy = true;
    notifyListeners();

    try {
      final inputImage = InputImage.fromFile(imageFile);
      final faces = await _mlService.detectFaces(inputImage);

      if (faces.isEmpty) return "No face detected in scan";

      final List<double> embedding = await _mlService.getEmbedding(imageFile, faces.first);
      
      Student? matchedStudent;
      double maxSimilarity = 0.0;

      for (var student in _students) {
        if (embedding.length != student.embedding.length) continue;

        double similarity = _mlService.compareEmbeddings(embedding, student.embedding);
        if (similarity > 0.60 && similarity > maxSimilarity) {
          maxSimilarity = similarity;
          matchedStudent = student;
        }
      }

      if (matchedStudent != null) {
        if (_recentlyMarkedStudents.contains(matchedStudent.id)) {
          return "Already marked in this session";
        }

        final attendance = Attendance(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          studentId: matchedStudent.id,
          studentName: matchedStudent.name,
          dateTime: DateTime.now(),
          subject: subject,
          branch: section,
          timeSlot: timeSlot,
          semester: semester,
          section: section,
        );
        
        if (matchedStudent.id.startsWith("mock")) {
          // Verify if already exists in mock logs today for this subject/slot
          final alreadyMarked = _mockLogs.any((log) =>
              log.studentId == matchedStudent!.id &&
              log.subject == subject &&
              log.timeSlot == timeSlot &&
              log.dateTime.year == attendance.dateTime.year &&
              log.dateTime.month == attendance.dateTime.month &&
              log.dateTime.day == attendance.dateTime.day);
          
          if (alreadyMarked) {
            throw Exception('Attendance already marked for this time slot');
          }
          _mockLogs.add(attendance);
        } else {
          await _firebaseService.markAttendance(attendance);
        }
        
        final studentId = matchedStudent.id;
        _recentlyMarkedStudents.add(studentId);
        Future.delayed(const Duration(seconds: 10), () {
          _recentlyMarkedStudents.remove(studentId);
        });

        await fetchTodayCount();
        return "Identity Verified: ${matchedStudent.name} (${(maxSimilarity * 100).toStringAsFixed(0)}%)";
      } else {
        return "Not Recognized (Max Score: ${maxSimilarity.toStringAsFixed(2)})";
      }
    } catch (e) {
      debugPrint('CONTROLLER ATTENDANCE ERROR: $e');
      if (e.toString().contains('already marked')) {
        return "Already marked for this time slot";
      }
      return e.toString().replaceAll('Exception: ', '');
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<List<Face>> detectFacesFromStream(CameraImage image, int sensorOrientation) async {
    final inputImage = _inputImageFromCameraImage(image, sensorOrientation);
    if (inputImage == null) return [];
    return await _mlService.detectFaces(inputImage);
  }

  InputImage? _inputImageFromCameraImage(CameraImage image, int sensorOrientation) {
    final bytes = _concatenatePlanes(image.planes);
    if (bytes == null) return null;

    final InputImageMetadata metadata = InputImageMetadata(
      size: Size(image.width.toDouble(), image.height.toDouble()),
      rotation: _getRotation(sensorOrientation),
      format: _getFormat(image.format.group),
      bytesPerRow: image.planes[0].bytesPerRow,
    );

    return InputImage.fromBytes(bytes: bytes, metadata: metadata);
  }

  Uint8List? _concatenatePlanes(List<Plane> planes) {
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in planes) {
      allBytes.putUint8List(plane.bytes);
    }
    return allBytes.done().buffer.asUint8List();
  }

  InputImageRotation _getRotation(int sensorOrientation) {
    switch (sensorOrientation) {
      case 0: return InputImageRotation.rotation0deg;
      case 90: return InputImageRotation.rotation90deg;
      case 180: return InputImageRotation.rotation180deg;
      case 270: return InputImageRotation.rotation270deg;
      default: return InputImageRotation.rotation0deg;
    }
  }

  InputImageFormat _getFormat(ImageFormatGroup format) {
    if (Platform.isAndroid) return InputImageFormat.nv21;
    if (Platform.isIOS) return InputImageFormat.bgra8888;
    return InputImageFormat.yuv420;
  }
}
