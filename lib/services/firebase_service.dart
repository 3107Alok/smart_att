import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/student.dart';
import '../models/attendance.dart';

class FirebaseService {
  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Auth
  Future<UserCredential?> signUp(String email, String password) async {
    try {
      return await _auth.createUserWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      return null;
    }
  }

  Future<UserCredential?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      return await _auth.signInWithCredential(credential);
    } catch (e) {
      return null;
    }
  }

  Future<UserCredential?> signIn(String email, String password) async {
    try {
      return await _auth.signInWithEmailAndPassword(email: email, password: password);
    } catch (e) {
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } catch (e) {
      rethrow;
    }
  }

  // Students CRUD
  Future<void> registerStudent(Student student) async {
    try {
      final mapData = student.toMap();
      await _db.collection('students').doc(student.id).set(mapData);
    } catch (e) {
      if (kDebugMode) debugPrint('Firestore Error during registration: $e');
    }
  }

  Future<void> updateStudent(Student student) async {
    try {
      final mapData = student.toMap();
      await _db.collection('students').doc(student.id).update(mapData);
    } catch (e) {
      if (kDebugMode) debugPrint('Firestore Error during update student: $e');
    }
  }

  Future<void> deleteStudent(String studentId) async {
    try {
      await _db.collection('students').doc(studentId).delete();
      // Clean up attendance records for this student
      final attendanceRefs = await _db.collection('attendance').where('studentId', isEqualTo: studentId).get();
      for (var doc in attendanceRefs.docs) {
        await doc.reference.delete();
      }
    } catch (e) {
      if (kDebugMode) debugPrint('Firestore Error: Could not delete student $studentId. $e');
    }
  }

  Future<List<Student>> getStudents() async {
    try {
      var snapshot = await _db.collection('students').get();
      return snapshot.docs.map((doc) => Student.fromMap(doc.data())).toList();
    } catch (e) {
      return [];
    }
  }

  // Attendance
  Future<void> markAttendance(Attendance attendance) async {
    try {
      // Deterministic ID: attendance_studentId_yyyyMMdd_timeSlot
      final dateStr = attendance.dateTime.toIso8601String().split('T')[0].replaceAll('-', '');
      final slotStr = attendance.timeSlot.replaceAll(' ', '').replaceAll(':', '').replaceAll('-', '_');
      final docId = 'att_${attendance.studentId}_${dateStr}_$slotStr';

      final docRef = _db.collection('attendance').doc(docId);
      final docSnapshot = await docRef.get();

      if (!docSnapshot.exists) {
        await docRef.set(attendance.toMap());
      } else {
        throw Exception('Attendance already marked for this time slot');
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<List<Attendance>> getAttendanceLogs() async {
    try {
      var snapshot = await _db.collection('attendance').get();
      
      List<Attendance> logs = snapshot.docs.map((doc) {
        try {
          return Attendance.fromMap(doc.data());
        } catch (e) {
          return null;
        }
      }).whereType<Attendance>().toList();

      logs.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      return logs;
    } catch (e) {
      return [];
    }
  }

  Future<List<Attendance>> getAttendanceForStudent(String studentId) async {
    try {
      var snapshot = await _db.collection('attendance').where('studentId', isEqualTo: studentId).get();
      
      List<Attendance> logs = snapshot.docs.map((doc) {
        try {
          return Attendance.fromMap(doc.data());
        } catch (e) {
          return null;
        }
      }).whereType<Attendance>().toList();

      logs.sort((a, b) => b.dateTime.compareTo(a.dateTime));
      return logs;
    } catch (e) {
      return [];
    }
  }

  Future<int> getTodayAttendanceCount() async {
    try {
      DateTime now = DateTime.now();
      DateTime startOfDay = DateTime(now.year, now.month, now.day);
      DateTime endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);

      var snapshot = await _db.collection('attendance')
          .where('dateTime', isGreaterThanOrEqualTo: startOfDay.toIso8601String())
          .where('dateTime', isLessThanOrEqualTo: endOfDay.toIso8601String())
          .get();
      
      final uniqueStudents = snapshot.docs.map((doc) => doc.data()['studentId'] as String).toSet();
      return uniqueStudents.length;
    } catch (e) {
      return 0;
    }
  }
}
