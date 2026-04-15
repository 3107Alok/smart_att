import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';
import 'controllers/auth_controller.dart';
import 'controllers/recognition_controller.dart';
import 'views/login_screen.dart';
import 'views/home_screen.dart';

// ─── Background Message Handler ───────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('📩 Background message: ${message.notification?.title}');
}

// ─── FCM Setup ────────────────────────────────────────────────────────────────
Future<void> _setupFirebaseMessaging() async {
  final messaging = FirebaseMessaging.instance;

  // Request permission (Android 13+, iOS)
  final settings = await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );
  debugPrint('🔔 Permission: ${settings.authorizationStatus}');

  // Log FCM token (use this in Firebase Console to test)
  final token = await messaging.getToken();
  debugPrint('📲 FCM Token: $token');

  // Foreground notification handler
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    debugPrint('📬 Foreground message: ${message.notification?.title}');
    debugPrint('   Body: ${message.notification?.body}');
    // FCM shows notifications automatically when app is in background/killed.
    // In foreground, you can show a SnackBar or in-app banner if needed.
  });
}

// ─── Main ─────────────────────────────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool isFirebaseInitialized = false;
  try {
    await Firebase.initializeApp();
    isFirebaseInitialized = true;

    // Register background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Setup FCM permissions, token, foreground listener
    await _setupFirebaseMessaging();
  } catch (e) {
    debugPrint('❌ Firebase initialization failed: $e');
  }

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthController()),
        ChangeNotifierProvider(create: (_) => RecognitionController()..initialize()),
      ],
      child: SmartAttendanceApp(isFirebaseInitialized: isFirebaseInitialized),
    ),
  );
}

// ─── App ──────────────────────────────────────────────────────────────────────
class SmartAttendanceApp extends StatelessWidget {
  final bool isFirebaseInitialized;
  const SmartAttendanceApp({super.key, required this.isFirebaseInitialized});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Attendance',
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      builder: (context, child) {
        if (!isFirebaseInitialized) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 80),
                    const SizedBox(height: 16),
                    const Text(
                      'Firebase Not Configured',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Add google-services.json (Android) or GoogleService-Info.plist (iOS) and enable Auth & Firestore.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        context.read<AuthController>().setMockAuthenticated(true);
                      },
                      child: const Text('Bypass to Login (Mock Mode)'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        return child!;
      },
      home: Consumer<AuthController>(
        builder: (context, auth, _) {
          return auth.isAuthenticated ? const HomeScreen() : const LoginScreen();
        },
      ),
    );
  }
}
