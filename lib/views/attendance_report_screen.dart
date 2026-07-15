import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/attendance.dart';
import '../controllers/recognition_controller.dart';
import '../services/export_service.dart';
import '../theme/app_theme.dart';

class AttendanceReportScreen extends StatefulWidget {
  const AttendanceReportScreen({super.key});

  @override
  State<AttendanceReportScreen> createState() => _AttendanceReportScreenState();
}

class _AttendanceReportScreenState extends State<AttendanceReportScreen> {
  List<Attendance> _logs = [];
  bool _isLoading = true;
  String _selectedFilter = "All";

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    final controller = context.read<RecognitionController>();
    final logs = await controller.getAttendanceLogs();
    if (mounted) {
      setState(() {
        _logs = logs;
        _isLoading = false;
      });
    }
  }

  List<Attendance> get _filteredLogs {
    final now = DateTime.now();
    if (_selectedFilter == "Today") {
      return _logs.where((log) => 
        log.dateTime.year == now.year &&
        log.dateTime.month == now.month &&
        log.dateTime.day == now.day
      ).toList();
    } else if (_selectedFilter == "Yesterday") {
      final yesterday = now.subtract(const Duration(days: 1));
      return _logs.where((log) => 
        log.dateTime.year == yesterday.year &&
        log.dateTime.month == yesterday.month &&
        log.dateTime.day == yesterday.day
      ).toList();
    } else if (_selectedFilter == "This Week") {
      final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
      final startOfToday = DateTime(startOfWeek.year, startOfWeek.month, startOfWeek.day);
      return _logs.where((log) => log.dateTime.isAfter(startOfToday.subtract(const Duration(seconds: 1)))).toList();
    }
    return _logs;
  }

  Future<void> _exportCSV() async {
    final filtered = _filteredLogs;
    if (filtered.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No records to export')),
      );
      return;
    }

    final path = await ExportService.exportToCSV(filtered);
    if (path == "PERMISSION_DENIED") {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Storage permission is required to export CSV')),
      );
    } else if (path != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('File saved in Download folder'),
          duration: Duration(seconds: 3),
        ),
      );
      debugPrint('EXPORT SUCCESS: $path');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Export failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredLogs;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: AppTheme.textPrimary),
        title: const Text('ATTENDANCE LOGS', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 18)),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.4),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
            ),
            child: IconButton(
              icon: const Icon(Icons.download_rounded, color: Color(0xFF10B981), size: 20),
              onPressed: _exportCSV,
              tooltip: 'Download CSV',
            ),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: Column(
          children: [
            // Filter Dropdown Bar (Filter logs by day/date)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: AppTheme.cardDecoration(borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  const Icon(Icons.filter_list_rounded, color: AppTheme.textSecondary, size: 20),
                  const SizedBox(width: 12),
                  const Text(
                    "Select Day:",
                    style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedFilter,
                        isExpanded: true,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.textSecondary),
                        style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() {
                              _selectedFilter = val;
                            });
                          }
                        },
                        items: ["All", "Today", "Yesterday", "This Week"]
                            .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                            .toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            // Logs List (Smaller cards)
            Expanded(
              child: _isLoading 
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF4F46E5)))
                : filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inventory_2_outlined, color: AppTheme.textSecondary.withValues(alpha: 0.2), size: 64),
                          const SizedBox(height: 16),
                          const Text('No records found', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final log = filtered[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: AppTheme.cardDecoration(borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppTheme.accentColor.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.person_rounded, color: AppTheme.textPrimary, size: 18),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      log.studentName,
                                      style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, fontSize: 14),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        _badge(log.subject),
                                        const SizedBox(width: 4),
                                        _badge(log.semester),
                                        const SizedBox(width: 4),
                                        _badge(log.section),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "${DateFormat('MMM dd, yyyy').format(log.dateTime)}  •  ${log.timeSlot}",
                                      style: const TextStyle(color: AppTheme.textSecondary, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppTheme.badgeSuccessBg,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: AppTheme.badgeSuccessText.withValues(alpha: 0.15)),
                                ),
                                child: const Text(
                                  'PRESENT',
                                  style: TextStyle(color: AppTheme.badgeSuccessText, fontSize: 8, fontWeight: FontWeight.w900, letterSpacing: 0.5),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppTheme.accentColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Color(0xFF4F46E5),
          fontSize: 8,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}
