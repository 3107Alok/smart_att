import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../controllers/recognition_controller.dart';
import '../services/sound_service.dart';
import '../theme/app_theme.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  CameraController? _controller;
  bool _isProcessing = false;
  List<Face> _faces = [];
  bool _isCameraReady = false;
  bool _isScanningMode = false; // Toggle to start camera scan
  String _message = "Align student face in the frame";
  
  String? _selectedSubject;
  String? _selectedSemester;
  String? _selectedSection;
  String? _selectedTimeSlot;

  final List<String> _subjects = ['Math', 'OS', 'DBMS', 'Java'];
  final List<String> _semesters = ['Semester 1', 'Semester 2', 'Semester 3', 'Semester 4', 'Semester 5', 'Semester 6', 'Semester 7', 'Semester 8'];
  final List<String> _sections = ['Section A', 'Section B', 'Section C'];

  @override
  void initState() {
    super.initState();
    _selectedTimeSlot = _getCurrentTimeSlot();
  }

  String _getCurrentTimeSlot() {
    final now = DateTime.now();
    final hour = now.hour;
    
    String formatPad(int h) {
      final hh = h % 12 == 0 ? 12 : h % 12;
      return hh.toString().padLeft(2, '0');
    }
    
    final ampm = now.hour >= 12 ? "PM" : "AM";
    final ampmNext = (now.hour + 1) >= 12 ? "PM" : "AM";
    
    return "${formatPad(hour)}:00 $ampm - ${formatPad(hour + 1)}:00 $ampmNext";
  }

  void _initializeCamera() async {
    setState(() => _isCameraReady = false);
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

      // Automatically scan if face is detected and stabilized
      if (faces.isNotEmpty && !_isProcessing) {
        _isProcessing = true;
        _scanFace();
      }
    } catch (e) {
      debugPrint('Stream processing error: $e');
    }
  }

  void _scanFace() async {
    if (_controller == null || !_controller!.value.isInitialized) {
      _isProcessing = false;
      return;
    }

    try {
      _selectedTimeSlot = _getCurrentTimeSlot();

      if (_controller!.value.isStreamingImages) {
        await _controller!.stopImageStream();
      }

      if (!mounted) return;
      final image = await _controller!.takePicture();
      final controller = context.read<RecognitionController>();
      
      final result = await controller.markAttendance(
        File(image.path), 
        _selectedSubject!, 
        _selectedSection!,
        _selectedSemester!,
        _selectedTimeSlot!
      );
      
      if (!mounted) return;
      setState(() {
        _message = result ?? "Wait...";
      });
      
      if (result != null && result.contains("Verified")) {
          SoundService().playAttendanceSound();
          
          // Toast overlay visual indication
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.greenAccent),
                  const SizedBox(width: 12),
                  Text(result, style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              backgroundColor: const Color(0xFF1E293B),
              duration: const Duration(seconds: 1),
            ),
          );

          // Restart stream for next student in 1.5 seconds automatically
          await Future.delayed(const Duration(milliseconds: 1500));
          if (mounted) {
            setState(() => _message = "Scan next student face");
            _startStream();
          }
      } else {
        // Restart stream immediately on failed matches
        await Future.delayed(const Duration(milliseconds: 1500));
        if (mounted) {
          setState(() => _message = result ?? "Align student face in the frame");
          _startStream();
        }
      }
    } catch (e) {
      debugPrint('Scan error: $e');
      setState(() => _message = 'Error: $e');
      _startStream();
    }
  }

  void _startStream() {
    _isProcessing = false;
    if (_controller != null && !_controller!.value.isStreamingImages) {
      _controller!.startImageStream((image) {
        _processCameraImage(image);
      });
    }
  }

  void _useCurrentClass() {
    final now = DateTime.now();
    final day = now.weekday; // 1 = Mon, 7 = Sun
    
    String subject;
    String semester;
    String section;
    
    switch (day) {
      case 1:
        subject = "Math";
        semester = "Semester 3";
        section = "Section A";
        break;
      case 2:
        subject = "OS";
        semester = "Semester 4";
        section = "Section B";
        break;
      case 3:
        subject = "DBMS";
        semester = "Semester 5";
        section = "Section A";
        break;
      case 4:
        subject = "Java";
        semester = "Semester 5";
        section = "Section B";
        break;
      default:
        subject = "DBMS";
        semester = "Semester 5";
        section = "Section A";
        break;
    }
    
    setState(() {
      _selectedSubject = subject;
      _selectedSemester = semester;
      _selectedSection = section;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Auto-filled current class: $subject ($semester, $section)'),
        backgroundColor: const Color(0xFF4F46E5),
      ),
    );
  }

  void _startAttendance() {
    if (_selectedSubject == null || _selectedSemester == null || _selectedSection == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select all class details first')),
      );
      return;
    }
    setState(() {
      _isScanningMode = true;
    });
    _initializeCamera();
  }

  void _stopAttendance() {
    _controller?.dispose();
    setState(() {
      _isScanningMode = false;
      _isCameraReady = false;
      _faces = [];
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(
          color: AppTheme.textPrimary,
          onPressed: _isScanningMode ? _stopAttendance : null,
        ),
        title: const Text('TAKE ATTENDANCE', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, letterSpacing: 2, fontSize: 20)),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: _isScanningMode 
            ? _buildScannerModeView()
            : _buildSetupModeView(),
      ),
    );
  }

  Widget _buildSetupModeView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: AppTheme.cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "SELECT CLASS DETAILS",
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 24),
                _buildDropdown(
                  value: _selectedSubject,
                  label: 'Subject',
                  items: _subjects,
                  onChanged: (val) => setState(() => _selectedSubject = val),
                ),
                const SizedBox(height: 20),
                _buildDropdown(
                  value: _selectedSemester,
                  label: 'Semester',
                  items: _semesters,
                  onChanged: (val) => setState(() => _selectedSemester = val),
                ),
                const SizedBox(height: 20),
                _buildDropdown(
                  value: _selectedSection,
                  label: 'Section',
                  items: _sections,
                  onChanged: (val) => setState(() => _selectedSection = val),
                ),
                const SizedBox(height: 28),

                // Use Current Class button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: _useCurrentClass,
                    icon: const Icon(Icons.flash_on_rounded, size: 20),
                    label: const Text(
                      "USE CURRENT CLASS",
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF4F46E5),
                      side: const BorderSide(color: Color(0xFF4F46E5), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // Start Button
          SizedBox(
            width: double.infinity,
            height: 64,
            child: ElevatedButton.icon(
              onPressed: _startAttendance,
              icon: const Icon(Icons.play_arrow_rounded, size: 28),
              label: const Text(
                "START SCANNING",
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentColor,
                foregroundColor: AppTheme.accentOnColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScannerModeView() {
    if (!_isCameraReady) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5)));
    }

    return Column(
      children: [
        // Camera frame card
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(40),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: [
                BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 40, offset: const Offset(0, 10)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(38),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CameraPreview(_controller!),
                  _ScannerOverlay(
                    message: _message, 
                    faces: _faces, 
                    cameraSize: _controller?.value.previewSize,
                  ),
                ],
              ),
            ),
          ),
        ),
        
        // Active session details banner
        Container(
          padding: const EdgeInsets.all(24.0),
          decoration: BoxDecoration(
            color: AppTheme.cardBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
            border: Border.all(color: AppTheme.cardBorder, width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.circle, color: Color(0xFF10B981), size: 10),
                  const SizedBox(width: 8),
                  Text(
                    "SCANNING: ${_selectedSubject} (${_selectedSemester}, ${_selectedSection})",
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _message.toUpperCase(),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _message.contains('Verified') 
                      ? const Color(0xFF10B981) 
                      : (_message.contains('Already') || _message.contains('Not')
                          ? const Color(0xFFEF4444)
                          : AppTheme.textSecondary),
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              // Stop scanning button
              TextButton.icon(
                onPressed: _stopAttendance,
                icon: const Icon(Icons.stop_circle_rounded, color: Color(0xFFEF4444)),
                label: const Text(
                  "STOP ATTENDANCE SESSION",
                  style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String? value,
    required String label,
    required List<String> items,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(), 
          style: const TextStyle(
            color: AppTheme.textSecondary, 
            fontSize: 10, 
            fontWeight: FontWeight.bold, 
            letterSpacing: 1,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          onChanged: onChanged,
          dropdownColor: Colors.white,
          elevation: 8,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.textSecondary),
          style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14, fontWeight: FontWeight.bold),
          decoration: InputDecoration(
            filled: true,
            fillColor: AppTheme.inputBg,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: AppTheme.accentColor, width: 1.5),
            ),
          ),
          items: items.map((item) => DropdownMenuItem(
            value: item,
            child: Text(item),
          )).toList(),
        ),
      ],
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  final String message;
  final List<Face> faces;
  final Size? cameraSize;
  
  const _ScannerOverlay({
    required this.message, 
    required this.faces, 
    this.cameraSize,
  });

  @override
  Widget build(BuildContext context) {
    const double scanWidth = 280;
    const double scanHeight = 360;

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
          width: scanWidth,
          height: scanHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1.5),
          ),
        ),

        // Animated Scanning Line
        _RepeatingScannerLine(width: scanWidth, height: scanHeight),

        // Decorative corners
        SizedBox(
          width: scanWidth + 10,
          height: scanHeight + 10,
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
  final double width;
  final double height;
  const _RepeatingScannerLine({required this.width, required this.height});

  @override
  State<_RepeatingScannerLine> createState() => _RepeatingScannerLineState();
}

class _RepeatingScannerLineState extends State<_RepeatingScannerLine> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat(reverse: true);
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
          top: (widget.height * _controller.value),
          child: Container(
            width: widget.width - 10,
            height: 3,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  const Color(0xFF4F46E5).withValues(alpha: 0.8),
                  Colors.transparent,
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4F46E5).withValues(alpha: 0.4),
                  blurRadius: 20,
                  spreadRadius: 2,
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
      ..color = const Color(0xFF4F46E5)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const length = 25.0;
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
      ..strokeWidth = 2.5
      ..color = const Color(0xFF10B981);

    for (final face in faces) {
      final rect = _scaleRect(
        rect: face.boundingBox,
        imageSize: imageSize,
        widgetSize: size,
      );
      
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(15)),
        paint,
      );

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
