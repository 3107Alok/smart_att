import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../controllers/recognition_controller.dart';
import '../models/student.dart';
import '../theme/app_theme.dart';

class StudentDetailScreen extends StatefulWidget {
  final Student student;
  const StudentDetailScreen({super.key, required this.student});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _historyItems = [];
  int _totalClasses = 0;
  int _presentCount = 0;
  int _absentCount = 0;
  double _attendanceRate = 100.0;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() async {
    final controller = context.read<RecognitionController>();
    
    // Fetch logs specific to the student
    final studentLogs = await controller.getStudentAttendanceHistory(widget.student.id);
    
    // Fetch all logs to reconstruct sessions held for this cohort
    final allLogs = await controller.getAttendanceLogs();
    
    final cohortSessions = allLogs
        .where((log) =>
            log.section == widget.student.section &&
            log.semester == widget.student.semester)
        .map((log) => "${log.dateTime.toIso8601String().split('T')[0]}_${log.subject}_${log.timeSlot}")
        .toSet();

    final List<Map<String, dynamic>> tempHistory = [];

    if (cohortSessions.isEmpty) {
      // Mock portfolio fallback timeline (under 5 days)
      final now = DateTime.now();
      final subject = widget.student.course == "CSE" ? "DBMS" : "OS";
      for (int i = 0; i < 5; i++) {
        final date = now.subtract(Duration(days: i));
        // Hardcode a nice realistic pattern for mock students
        final isPresent = (widget.student.id == "mock_1" && i != 2) || // Alok Singh (absent 13 Jul)
                          (widget.student.id == "mock_2" && i % 2 == 0) || // Chirag (alternate days)
                          (!widget.student.id.startsWith("mock") && i == 0); // Real added student (present today)
        
        tempHistory.add({
          "date": date,
          "subject": subject,
          "status": isPresent ? "Present" : "Absent",
        });
      }
    } else {
      for (var session in cohortSessions) {
        final parts = session.split('_');
        final dateStr = parts[0];
        final subject = parts[1];
        final timeSlot = parts[2];
        final date = DateTime.parse(dateStr);

        final isPresent = studentLogs.any((log) =>
            log.dateTime.toIso8601String().split('T')[0] == dateStr &&
            log.subject == subject &&
            log.timeSlot == timeSlot);

        tempHistory.add({
          "date": date,
          "subject": subject,
          "status": isPresent ? "Present" : "Absent",
        });
      }
      tempHistory.sort((a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
    }

    if (mounted) {
      setState(() {
        _historyItems = tempHistory;
        _totalClasses = tempHistory.length;
        _presentCount = tempHistory.where((item) => item['status'] == "Present").length;
        _absentCount = _totalClasses - _presentCount;
        _attendanceRate = _totalClasses == 0 ? 100.0 : (_presentCount / _totalClasses * 100);
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: AppTheme.textPrimary),
        title: const Text('STUDENT ANALYTICS', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 18)),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5)))
            : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    // Profile Header Card
                    _buildProfileHeaderCard(),
                    const SizedBox(height: 24),

                    // Metrics Dashboard Grid
                    _buildMetricsGrid(),
                    const SizedBox(height: 28),

                    // History Title
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "ATTENDANCE CHECKLIST HISTORY",
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Timeline List
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _historyItems.length,
                      itemBuilder: (context, index) {
                        final item = _historyItems[index];
                        final date = item['date'] as DateTime;
                        final isPresent = item['status'] == "Present";
                        final shortDate = DateFormat('dd MMM').format(date);

                        return IntrinsicHeight(
                          child: Row(
                            children: [
                              // Left: Date string
                              SizedBox(
                                width: 56,
                                child: Text(
                                  shortDate,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              // Center: Timeline Dot & Connecting Line
                              Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: isPresent 
                                          ? const Color(0xFF10B981).withValues(alpha: 0.15) 
                                          : const Color(0xFFEF4444).withValues(alpha: 0.15),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      isPresent ? Icons.check_rounded : Icons.close_rounded,
                                      color: isPresent ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                                      size: 14,
                                    ),
                                  ),
                                  if (index != _historyItems.length - 1)
                                    Expanded(
                                      child: Container(
                                        width: 2,
                                        color: Colors.white24,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 16),
                              // Right: Subject and status details
                              Expanded(
                                child: Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: AppTheme.cardDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item['subject'],
                                            style: const TextStyle(
                                              color: AppTheme.textPrimary,
                                              fontWeight: FontWeight.w900,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            widget.student.course,
                                            style: const TextStyle(
                                              color: AppTheme.textSecondary,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        isPresent ? "Present" : "Absent",
                                        style: TextStyle(
                                          color: isPresent ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                                          fontWeight: FontWeight.w900,
                                          fontSize: 12,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildProfileHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        children: [
          Container(
            height: 64,
            width: 64,
            decoration: BoxDecoration(
              color: AppTheme.accentColor.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Center(
              child: Text(
                widget.student.name[0].toUpperCase(),
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.student.name,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Roll: ${widget.student.rollNumber}",
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _badge(widget.student.course),
                    const SizedBox(width: 8),
                    _badge(widget.student.semester),
                    const SizedBox(width: 8),
                    _badge(widget.student.section),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppTheme.accentColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF4F46E5),
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildMetricsGrid() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        children: [
          // Circular Rate Progress Indicator
          Column(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    height: 84,
                    width: 84,
                    child: CircularProgressIndicator(
                      value: _attendanceRate / 100,
                      strokeWidth: 8,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                      color: const Color(0xFF4F46E5),
                    ),
                  ),
                  Text(
                    "${_attendanceRate.toStringAsFixed(0)}%",
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                "ATTENDANCE",
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(width: 32),

          // Numerical Info Stats Grid
          Expanded(
            child: Column(
              children: [
                _buildStatRow("Total Lectures", "$_totalClasses", const Color(0xFF4F46E5)),
                const SizedBox(height: 12),
                _buildStatRow("Lectures Attended", "$_presentCount", const Color(0xFF10B981)),
                const SizedBox(height: 12),
                _buildStatRow("Lectures Missed", "$_absentCount", const Color(0xFFEF4444)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}
