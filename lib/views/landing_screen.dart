import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../controllers/auth_controller.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen> with TickerProviderStateMixin {
  late AnimationController _logoController;
  late Animation<double> _logoScale;
  
  late AnimationController _scannerController;
  late Animation<double> _scannerSweep;

  late AnimationController _fadeController;
  late Animation<double> _textFade;
  late Animation<double> _textSlide;

  @override
  void initState() {
    super.initState();

    // 1. Logo Scale Bounce Animation
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _logoScale = CurvedAnimation(
      parent: _logoController,
      curve: Curves.elasticOut,
    );

    // 2. Scanner Laser Sweep Animation (Repeats back and forth)
    _scannerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _scannerSweep = CurvedAnimation(
      parent: _scannerController,
      curve: Curves.easeInOut,
    );

    // 3. Text Fade and Slide Up Animation
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _textFade = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    _textSlide = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(
        parent: _fadeController,
        curve: Curves.easeOutBack,
      ),
    );

    // Start animations in sequence
    _logoController.forward().then((_) {
      _fadeController.forward();
    });

    // Auto navigate after 3.2 seconds
    Timer(const Duration(milliseconds: 3200), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => const AuthWrapper(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(opacity: animation, child: child);
            },
            transitionDuration: const Duration(milliseconds: 600),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _scannerController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double logoSize = 120.0;

    return Scaffold(
      body: AnimatedMeshBackground(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Logo with face-scan laser line sweep animation overlay
              ScaleTransition(
                scale: _logoScale,
                child: SizedBox(
                  width: logoSize,
                  height: logoSize,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Base Shield Logo
                      const ShieldLogo(size: logoSize),
                      
                      // Moving Cyan Laser Scanning line (clipt inside shield shape limits roughly)
                      AnimatedBuilder(
                        animation: _scannerSweep,
                        builder: (context, child) {
                          return Positioned(
                            top: logoSize * 0.15 + (_scannerSweep.value * (logoSize * 0.65)),
                            left: logoSize * 0.12,
                            right: logoSize * 0.12,
                            child: Column(
                              children: [
                                Container(
                                  height: 2.5,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF22D3EE), // Bright cyan scanning laser
                                    borderRadius: BorderRadius.circular(1),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF06B6D4).withValues(alpha: 0.8),
                                        blurRadius: 10,
                                        spreadRadius: 2.5,
                                      ),
                                    ],
                                  ),
                                ),
                                // Faint scanning glow sweep zone
                                Container(
                                  height: 8,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        const Color(0xFF22D3EE).withValues(alpha: 0.15),
                                        const Color(0xFF22D3EE).withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Title and subtitle fade-in animations
              AnimatedBuilder(
                animation: _fadeController,
                builder: (context, child) {
                  return Transform.translate(
                    offset: Offset(0, _textSlide.value),
                    child: FadeTransition(
                      opacity: _textFade,
                      child: child,
                    ),
                  );
                },
                child: Column(
                  children: [
                    const Text(
                      "ATTENDX",
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "SMART ATTENDANCE COMPANION",
                      style: TextStyle(
                        color: AppTheme.textSecondary.withValues(alpha: 0.7),
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 60),
              
              // Small loading spinner
              FadeTransition(
                opacity: _textFade,
                child: const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4F46E5)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Authentication Wrapper ───────────────────────────────────────────────────
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return auth.isAuthenticated ? const HomeScreen() : const LoginScreen();
  }
}
