import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../controllers/recognition_controller.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  CameraController? _controller;
  final _nameController = TextEditingController();
  final _rollController = TextEditingController();
  final _courseController = TextEditingController();
  final _semesterController = TextEditingController();
  final _sectionController = TextEditingController();
  bool _isProcessing = false;
  List<Face> _faces = [];
  bool _isCameraReady = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
  }

  void _initializeCamera() async {
    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere((c) => c.lensDirection == CameraLensDirection.front);
    _controller = CameraController(
      frontCamera, 
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.nv21 : ImageFormatGroup.bgra8888,
    );
    await _controller!.initialize();
    _startStream();

    if (mounted) setState(() => _isCameraReady = true);
  }

  void _processCameraImage(CameraImage image) async {
    try {
      final faces = await context.read<RecognitionController>().detectFacesFromStream(image, _controller!.description.sensorOrientation);
      if (mounted) {
        setState(() {
          _faces = faces;
        });
      }
    } catch (e) {
      debugPrint('Stream processing error: $e');
    } finally {
      await Future.delayed(const Duration(milliseconds: 100));
      _isProcessing = false;
    }
  }

  void _register() async {
    if (_nameController.text.isEmpty || 
        _rollController.text.isEmpty || 
        _courseController.text.isEmpty || 
        _semesterController.text.isEmpty || 
        _sectionController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill all student details")),
      );
      return;
    }
    if (_controller == null || !_controller!.value.isInitialized) return;

    try {
      if (_controller!.value.isStreamingImages) {
        await _controller!.stopImageStream();
      }

      if (!mounted) return;
      final image = await _controller!.takePicture();
      final controller = context.read<RecognitionController>();
      
      final error = await controller.registerStudent(
        _nameController.text,
        _rollController.text,
        _courseController.text,
        _semesterController.text,
        _sectionController.text,
        File(image.path),
      );

      if (!mounted) return;
      if (error == null) {
          await controller.fetchStudents();
          if (!mounted) return;
          
          SoundService().playRegistrationSound();
          _showSuccessDialog(_nameController.text);
      } else {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
          _startStream();
      }
    } catch (e) {
      debugPrint('Registration error: $e');
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _showSuccessDialog(String name) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: AppTheme.cardBorder, width: 1.5)),
        title: const Row(
          children: [
            Icon(Icons.check_circle_outline_rounded, color: Color(0xFF10B981), size: 28),
            SizedBox(width: 10),
            Text('SUCCESS', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 18)),
          ],
        ),
        content: Text('$name has been registered successfully.', style: const TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w500)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context); // Go back to home
            },
            child: const Text('OK', style: TextStyle(color: Color(0xFF4F46E5), fontWeight: FontWeight.bold, fontSize: 15)),
          ),
        ],
      ),
    );
  }

  void _startStream() {
    if (_controller != null && !_controller!.value.isStreamingImages) {
      _controller!.startImageStream((image) {
        if (!_isProcessing) {
          _isProcessing = true;
          _processCameraImage(image);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isCameraReady) {
      return const Scaffold(
        backgroundColor: AppTheme.primaryBgColor,
        body: Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5))),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: AppTheme.textPrimary),
        title: const Text('ENROLL STUDENT', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 18)),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Column(
            children: [
              const SizedBox(height: 6),
              // Camera centered alone at the top (size 210)
              Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 210,
                    height: 210,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF4F46E5).withValues(alpha: 0.2),
                          blurRadius: 28,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: CameraPreview(_controller!),
                    ),
                  ),
                  _ScannerOverlay(
                    faces: _faces, 
                    cameraSize: _controller?.value.previewSize,
                    size: 210,
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Form inputs (compact container)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: AppTheme.cardDecoration(),
                child: Column(
                  children: [
                    _buildTextField(
                      controller: _nameController,
                      label: 'Full Name',
                      icon: Icons.person_outline_rounded,
                    ),
                    const SizedBox(height: 10),
                    _buildTextField(
                      controller: _rollController,
                      label: 'Roll Number',
                      icon: Icons.badge_outlined,
                    ),
                    const SizedBox(height: 10),
                    _buildTextField(
                      controller: _courseController,
                      label: 'Branch',
                      icon: Icons.school_outlined,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(
                            controller: _semesterController,
                            label: 'Sem',
                            icon: Icons.calendar_today_outlined,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildTextField(
                            controller: _sectionController,
                            label: 'Sec',
                            icon: Icons.group_work_outlined,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // CAPTURE & ENROLL Action Button
              Consumer<RecognitionController>(
                builder: (context, controller, _) {
                  return SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: controller.isBusy ? null : _register,
                      icon: controller.isBusy 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: AppTheme.accentOnColor, strokeWidth: 2))
                        : const Icon(Icons.camera_enhance_rounded),
                      label: Text(
                        controller.isBusy ? 'REGISTERING...' : 'CAPTURE & ENROLL',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15, letterSpacing: 1.1),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentColor,
                        foregroundColor: AppTheme.accentOnColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                    ),
                  );
                }
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(), 
          style: const TextStyle(
            color: AppTheme.textSecondary, 
            fontSize: 9, 
            fontWeight: FontWeight.bold, 
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: AppTheme.textSecondary, size: 16),
            filled: true,
            fillColor: AppTheme.inputBg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppTheme.accentColor, width: 1.5),
            ),
          ),
        ),
      ],
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  final List<Face> faces;
  final Size? cameraSize;
  final double size;
  
  const _ScannerOverlay({
    required this.faces, 
    this.cameraSize,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final scanAreaSize = size;
    
    return Stack(
      alignment: Alignment.center,
      children: [
        // Real-time Bounding Boxes
        if (cameraSize != null)
          Positioned.fill(
            child: CustomPaint(
              painter: _FaceBoxPainter(
                faces: faces,
                imageSize: cameraSize!,
              ),
            ),
          ),

        // Scanning Overlay Frame (Glassy)
        Container(
          width: scanAreaSize,
          height: scanAreaSize,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1), width: 1.5),
          ),
        ),

        // Animated Scanning Line
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(seconds: 2),
          builder: (context, value, child) {
            return Positioned(
              top: (scanAreaSize * value),
              child: Container(
                width: scanAreaSize - 4,
                height: 2,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF6366F1).withValues(alpha: 0),
                      const Color(0xFF6366F1),
                      const Color(0xFF6366F1).withValues(alpha: 0),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withValues(alpha: 0.5),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
              ),
            );
          },
          onEnd: () {}, // Handled by repeating via a loop if needed, but for now simple 1-pass is fine or I'll use a better repeating method below
        ),
        
        // Repeating Animation Hack for Stateless
        _RepeatingScannerLine(size: scanAreaSize),

        // Decorative corners
        SizedBox(
          width: scanAreaSize + 10,
          height: scanAreaSize + 10,
          child: Stack(
            children: [
              _buildCorner(Alignment.topLeft),
              _buildCorner(Alignment.topRight),
              _buildCorner(Alignment.bottomLeft),
              _buildCorner(Alignment.bottomRight),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCorner(Alignment alignment) {
    return Align(
      alignment: alignment,
      child: SizedBox(
        width: 50,
        height: 50,
        child: CustomPaint(
          painter: _CornerPainter(alignment),
        ),
      ),
    );
  }
}

class _RepeatingScannerLine extends StatefulWidget {
  final double size;
  const _RepeatingScannerLine({required this.size});

  @override
  State<_RepeatingScannerLine> createState() => _RepeatingScannerLineState();
}

class _RepeatingScannerLineState extends State<_RepeatingScannerLine> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Positioned(
          top: widget.size * _controller.value,
          child: Container(
            width: widget.size - 4,
            height: 2,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.transparent, Color(0xFF6366F1), Colors.transparent],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withValues(alpha: 0.3),
                  blurRadius: 15,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CornerPainter extends CustomPainter {
  final Alignment alignment;
  _CornerPainter(this.alignment);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF6366F1)
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const length = 20.0;
    final path = Path();

    if (alignment == Alignment.topLeft) {
      path.moveTo(0, length);
      path.lineTo(0, 0);
      path.lineTo(length, 0);
    } else if (alignment == Alignment.topRight) {
      path.moveTo(size.width - length, 0);
      path.lineTo(size.width, 0);
      path.lineTo(size.width, length);
    } else if (alignment == Alignment.bottomLeft) {
      path.moveTo(0, size.height - length);
      path.lineTo(0, size.height);
      path.lineTo(length, size.height);
    } else if (alignment == Alignment.bottomRight) {
      path.moveTo(size.width - length, size.height);
      path.lineTo(size.width, size.height);
      path.lineTo(size.width, size.height - length);
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

class _FaceBoxPainter extends CustomPainter {
  final List<Face> faces;
  final Size imageSize;

  _FaceBoxPainter({required this.faces, required this.imageSize});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..color = const Color(0xFF10B981); // Emerald for detection

    for (final face in faces) {
      final rect = _scaleRect(
        rect: face.boundingBox,
        imageSize: imageSize,
        widgetSize: size,
      );
      
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(12)),
        paint,
      );

      // Decorative dots
      final dotPaint = Paint()..color = const Color(0xFF10B981);
      canvas.drawCircle(rect.topLeft, 4, dotPaint);
      canvas.drawCircle(rect.topRight, 4, dotPaint);
      canvas.drawCircle(rect.bottomLeft, 4, dotPaint);
      canvas.drawCircle(rect.bottomRight, 4, dotPaint);
    }
  }

  Rect _scaleRect({
    required Rect rect,
    required Size imageSize,
    required Size widgetSize,
  }) {
    // Note: Sensor orientation can vary, but standard back is landscape.
    // Front camera often needs mirroring.
    final double scaleX = widgetSize.width / imageSize.height;
    final double scaleY = widgetSize.height / imageSize.width;

    return Rect.fromLTRB(
      (imageSize.height - rect.right) * scaleX,
      rect.top * scaleY,
      (imageSize.height - rect.left) * scaleX,
      rect.bottom * scaleY,
    );
  }

  @override
  bool shouldRepaint(_FaceBoxPainter oldDelegate) {
    return oldDelegate.faces != faces;
  }
}
