import 'package:flutter/material.dart';
import 'dart:ui';

class AppTheme {
  // Color Palette from the reference image (Soft lavender-periwinkle theme)
  static const Color primaryBgColor = Color(0xFFC5CFFE); // Soft periwinkle/lavender
  static const Color secondaryBgColor = Color(0xFFE2E7FE); // Lighter lavender-blue
  
  static const Color textPrimary = Color(0xFF0F172A); // Slate 900
  static const Color textSecondary = Color(0xFF475569); // Slate 600
  static const Color textMuted = Color(0xFF94A3B8); // Slate 400
  
  static const Color accentColor = Color(0xFF9EADFC); // Soft periwinkle action accent
  static const Color accentOnColor = Color(0xFF1E293B); // Dark slate text for periwinkle buttons
  
  static const Color cardBg = Color(0xA6FFFFFF); // Glassy white (65% opacity)
  static const Color cardBorder = Color(0x66FFFFFF); // Glassy white border (40% opacity)
  
  static const Color inputBg = Color(0xFFEBF0FF); // Very soft periwinkle-gray
  
  // Status/Badge Colors
  static const Color badgeSuccessBg = Color(0xFFE0E7FF); // Soft indigo/blue (Verified)
  static const Color badgeSuccessText = Color(0xFF4F46E5);
  
  static const Color badgeErrorBg = Color(0xFFFEE2E2); // Soft red (Failed)
  static const Color badgeErrorText = Color(0xFFEF4444);
 
  // Background Gradient
  static const Gradient backgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      primaryBgColor,
      secondaryBgColor,
    ],
  );

  // Card Decoration
  static BoxDecoration cardDecoration({
    BorderRadius? borderRadius,
    Color? color,
  }) {
    return BoxDecoration(
      color: color ?? cardBg,
      borderRadius: borderRadius ?? BorderRadius.circular(24),
      border: Border.all(color: cardBorder, width: 1.5),
    );
  }

  // Text Styles
  static TextStyle get titleStyle => const TextStyle(
    color: textPrimary,
    fontSize: 24,
    fontWeight: FontWeight.w900,
    letterSpacing: -0.5,
  );

  static TextStyle get subtitleStyle => const TextStyle(
    color: textSecondary,
    fontSize: 14,
    fontWeight: FontWeight.bold,
  );
}

class AnimatedMeshBackground extends StatefulWidget {
  final Widget child;
  const AnimatedMeshBackground({super.key, required this.child});

  @override
  State<AnimatedMeshBackground> createState() => _AnimatedMeshBackgroundState();
}

class _AnimatedMeshBackgroundState extends State<AnimatedMeshBackground> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 18),
    )..repeat(reverse: true);
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Base gradient background
        Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: AppTheme.backgroundGradient,
          ),
        ),
        // Animated soft blur blobs
        AnimatedBuilder(
          animation: _animation,
          builder: (context, child) {
            final xOffset1 = 50 * _animation.value;
            final yOffset1 = 70 * (1 - _animation.value);
            final xOffset2 = 60 * (1 - _animation.value);
            final yOffset2 = 50 * _animation.value;

            return Stack(
              children: [
                // Top Right Blob
                Positioned(
                  top: -80 + yOffset1,
                  right: -80 + xOffset1,
                  child: Container(
                    width: 320,
                    height: 320,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF9EADFC).withValues(alpha: 0.55),
                          const Color(0xFF9EADFC).withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                // Bottom Left Blob
                Positioned(
                  bottom: -100 + yOffset2,
                  left: -100 + xOffset2,
                  child: Container(
                    width: 350,
                    height: 350,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFF818CF8).withValues(alpha: 0.45),
                          const Color(0xFF818CF8).withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        // Frosted glass filter to blend the blobs
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 45, sigmaY: 45),
            child: Container(
              color: Colors.white.withValues(alpha: 0.02),
            ),
          ),
        ),
        // Foreground child content
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class ShieldLogo extends StatelessWidget {
  final double size;
  const ShieldLogo({super.key, this.size = 80});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ShieldPainter(),
      ),
    );
  }
}

class _ShieldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Draw Shield Path
    final shieldPath = Path();
    shieldPath.moveTo(w * 0.5, 0); // Top center peak
    shieldPath.quadraticBezierTo(w * 0.85, h * 0.05, w * 0.9, h * 0.2); // Top right shoulder
    shieldPath.quadraticBezierTo(w * 0.95, h * 0.6, w * 0.5, h * 0.95); // Bottom center tip
    shieldPath.quadraticBezierTo(w * 0.05, h * 0.6, w * 0.1, h * 0.2); // Bottom left curve
    shieldPath.quadraticBezierTo(w * 0.15, h * 0.05, w * 0.5, 0); // Top left shoulder
    shieldPath.close();

    // Shield Gradient
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF60A5FA), // Light Blue
          Color(0xFF3B82F6), // Blue
          Color(0xFF6366F1), // Indigo
          Color(0xFF8B5CF6), // Purple
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.fill;

    // Draw shadow under the shield
    canvas.drawShadow(shieldPath, Colors.black.withValues(alpha: 0.3), 8, true);
    
    // Draw the shield base
    canvas.drawPath(shieldPath, paint);

    // 2. Draw white/periwinkle student-checkmark glyph inside
    final glyphPaint = Paint()
      ..color = const Color(0xFFEBF0FF) // Light periwinkle/white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Draw circular head
    canvas.drawCircle(Offset(w * 0.5, h * 0.32), w * 0.1, glyphPaint);

    // Draw checkmark & shoulder sweep path
    final checkPath = Path();
    // Shoulder start
    checkPath.moveTo(w * 0.35, h * 0.48);
    // Shoulder curve under head
    checkPath.quadraticBezierTo(w * 0.5, h * 0.52, w * 0.65, h * 0.48);
    // Right shoulder down to checkmark dip
    checkPath.quadraticBezierTo(w * 0.6, h * 0.62, w * 0.48, h * 0.68);
    // Left shoulder down to checkmark dip
    checkPath.lineTo(w * 0.3, h * 0.56);
    checkPath.quadraticBezierTo(w * 0.22, h * 0.52, w * 0.25, h * 0.58);
    // Sweeping checkmark dip
    checkPath.lineTo(w * 0.44, h * 0.76);
    checkPath.quadraticBezierTo(w * 0.48, h * 0.8, w * 0.52, h * 0.74);
    // Sweeping checkmark tail going up to top right
    checkPath.lineTo(w * 0.82, h * 0.26);
    checkPath.quadraticBezierTo(w * 0.86, h * 0.22, w * 0.8, h * 0.24);
    // Inner checkmark line going back down
    checkPath.lineTo(w * 0.48, h * 0.68);
    checkPath.close();

    canvas.drawPath(checkPath, glyphPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
