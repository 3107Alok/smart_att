import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';
import 'controllers/auth_controller.dart';
import 'controllers/recognition_controller.dart';
import 'views/landing_screen.dart';

// ─── Background Message Handler ───────────────────────────────────────────────
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

// ─── FCM Setup ────────────────────────────────────────────────────────────────
Future<void> _setupFirebaseMessaging() async {
  final messaging = FirebaseMessaging.instance;

  // Request permission (Android 13+, iOS)
  await messaging.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  // Foreground notification handler
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    // Notifications are handled automatically when app is in background/killed.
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
    // Firebase init failed — app will show configuration error screen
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
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.black, // Solid black status bar background
      statusBarIconBrightness: Brightness.light, // White icons for battery, wifi, and time
      statusBarBrightness: Brightness.dark, // White text on iOS
    ));
    return MaterialApp(
      title: 'AttendX',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF9EADFC),
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.black, // Solid black background
            statusBarIconBrightness: Brightness.light, // White icons
            statusBarBrightness: Brightness.dark, // White icons on iOS
          ),
        ),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      builder: (context, child) {
        if (!isFirebaseInitialized) {
          return Scaffold(
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFC5CFFE), Color(0xFFE2E7FE)],
                ),
              ),
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Container(
                    padding: const EdgeInsets.all(28.0),
                    decoration: BoxDecoration(
                      color: const Color(0xA6FFFFFF),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: const Color(0x66FFFFFF), width: 1.5),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline_rounded, color: Color(0xFFEF4444), size: 80),
                        const SizedBox(height: 20),
                        const Text(
                          'Firebase Not Configured',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24, 
                            fontWeight: FontWeight.w900, 
                            color: Color(0xFF0F172A),
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Add google-services.json (Android) or GoogleService-Info.plist (iOS) and enable Auth & Firestore.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 32),
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: () {
                              context.read<AuthController>().setMockAuthenticated(true);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF9EADFC),
                              foregroundColor: const Color(0xFF1E293B),
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            child: const Text(
                              'Bypass to Login (Mock Mode)',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        return child!;
      },
      home: const LandingScreen(),
    );
  }
}
