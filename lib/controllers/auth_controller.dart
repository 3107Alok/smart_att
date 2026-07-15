import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firebase_service.dart';

class AuthController extends ChangeNotifier {
  final FirebaseService _firebaseService = FirebaseService();
  User? _user;
  bool _isMocked = false;

  String _facultyName = "DR. ALOK SINGH";
  String _facultyCollege = "KIET Group of Institutions";
  String _facultyDepartment = "Computer Science & Engineering";

  User? get user => _user;
  bool get isAuthenticated => _isMocked || _user != null;

  String get facultyName => _facultyName;
  String get facultyCollege => _facultyCollege;
  String get facultyDepartment => _facultyDepartment;

  AuthController() {
    try {
      FirebaseAuth.instance.authStateChanges().listen((User? user) {
        _user = user;
        if (user != null) {
          loadFacultyProfile();
        }
        notifyListeners();
      });
    } catch (e) {
      debugPrint('Firebase Auth not available: $e');
    }
  }

  Future<void> loadFacultyProfile() async {
    if (_user != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('faculties').doc(_user!.uid).get();
        if (doc.exists) {
          final data = doc.data()!;
          _facultyName = data['name'] ?? _facultyName;
          _facultyCollege = data['college'] ?? _facultyCollege;
          _facultyDepartment = data['department'] ?? _facultyDepartment;
          notifyListeners();
        }
      } catch (e) {
        debugPrint('Error loading faculty profile: $e');
      }
    }
  }

  Future<void> updateFacultyProfile(String name, String college, String department) async {
    _facultyName = name.toUpperCase();
    _facultyCollege = college;
    _facultyDepartment = department;
    notifyListeners();

    if (_user != null) {
      try {
        await FirebaseFirestore.instance.collection('faculties').doc(_user!.uid).set({
          'name': name.toUpperCase(),
          'college': college,
          'department': department,
        });
      } catch (e) {
        debugPrint('Error saving faculty profile: $e');
      }
    }
  }

  void setMockAuthenticated(bool value) {
    _isMocked = value;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    if (_isMocked || (email == 'admin@test.com' && !_isFirebaseAvailable())) {
      setMockAuthenticated(true);
      return true;
    }
    final result = await _firebaseService.signIn(email, password);
    return result != null;
  }

  Future<bool> register(String email, String password) async {
    final result = await _firebaseService.signUp(email, password);
    return result != null;
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    if (_isMocked) return true;
    try {
      await _firebaseService.sendPasswordResetEmail(email);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    final result = await _firebaseService.signInWithGoogle();
    return result != null;
  }

  bool _isFirebaseAvailable() {
    try {
      FirebaseAuth.instance;
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> logout() async {
    _isMocked = false;
    try {
      await _firebaseService.signOut();
    } catch (_) {}
    notifyListeners();
  }
}
