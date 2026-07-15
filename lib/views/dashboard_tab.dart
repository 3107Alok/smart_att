import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../controllers/recognition_controller.dart';
import '../models/attendance.dart';
import '../theme/app_theme.dart';
import 'attendance_report_screen.dart';
import 'student_list_screen.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  String _selectedFilter = "Today";
  DateTimeRange? _customRange;
  List<Attendance> _filteredLogs = [];

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<RecognitionController>();
    final students = controller.students;
    final totalStudents = students.isEmpty ? 1 : students.length;

    _updateFilteredLogs(controller);

    // Dynamic calculations based on filter selection
    final uniquePresent = _filteredLogs.map((log) => log.studentId).toSet().length;
    final absentCount = totalStudents - uniquePresent < 0 ? 0 : totalStudents - uniquePresent;
    final attendanceRate = (uniquePresent / totalStudents * 100).clamp(0, 100).toDouble();

    // ─── Calculate Dynamic Weekly Attendance Rates ───────────────────────────────
    final logs = controller.mockLogs;
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final List<Map<String, dynamic>> weeklyData = [];
    final weekDays = ["Mon", "Tue", "Wed", "Thu", "Fri"];

    for (int i = 1; i <= 5; i++) {
      final dayLabel = weekDays[i - 1];
      final dayDate = monday.add(Duration(days: i - 1));
      
      final dayLogs = logs.where((log) =>
          log.dateTime.year == dayDate.year &&
          log.dateTime.month == dayDate.month &&
          log.dateTime.day == dayDate.day).toList();

      final uniquePresentsOnDay = dayLogs.map((log) => log.studentId).toSet().length;
      final rate = (uniquePresentsOnDay / totalStudents * 100).clamp(0, 100).toDouble();
      weeklyData.add({'day': dayLabel, 'rate': rate});
    }

    final totalWeeklyRate = weeklyData.map((d) => d['rate'] as double).reduce((a, b) => a + b);
    final avgWeeklyRate = totalWeeklyRate / 5;

    var highestDay = "Mon";
    var highestRate = -1.0;
    for (final dayInfo in weeklyData) {
      if (dayInfo['rate'] > highestRate) {
        highestRate = dayInfo['rate'];
        highestDay = dayInfo['day'];
      }
    }

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 0, bottom: 100.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          // Small clean metrics cards (Rate card removed, Enrolled clickable, smaller sizes)
          Row(
            children: [
              _metricSmallCard("Today's Present", "$uniquePresent", const Color(0xFF10B981), Icons.check_circle_outline_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const StudentListScreen()));
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                      decoration: AppTheme.cardDecoration(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Color(0x1A4F46E5),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.people_outline_rounded, color: Color(0xFF4F46E5), size: 16),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "$totalStudents",
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.textPrimary,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            "Enrolled",
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Custom Weekly Bar Chart
          _buildWeeklyChartCard(weeklyData, avgWeeklyRate, highestDay, highestRate),
          const SizedBox(height: 16),

          // Report & Dropdown Selector Card
          _buildReportFilterCard(uniquePresent, absentCount, attendanceRate),
          const SizedBox(height: 16),

          // Recent Attendance Dates Tracker list
          const Text(
            "RECENT ATTENDANCE",
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          _buildRecentAttendanceList(controller),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _updateFilteredLogs(RecognitionController controller) {
    final logs = controller.mockLogs;
    final now = DateTime.now();

    if (_selectedFilter == "Today") {
      _filteredLogs = logs.where((log) =>
          log.dateTime.year == now.year &&
          log.dateTime.month == now.month &&
          log.dateTime.day == now.day).toList();
    } else if (_selectedFilter == "Yesterday") {
      final yesterday = now.subtract(const Duration(days: 1));
      _filteredLogs = logs.where((log) =>
          log.dateTime.year == yesterday.year &&
          log.dateTime.month == yesterday.month &&
          log.dateTime.day == yesterday.day).toList();
    } else if (_selectedFilter == "This Week") {
      final weekAgo = now.subtract(const Duration(days: 7));
      _filteredLogs = logs.where((log) => log.dateTime.isAfter(weekAgo)).toList();
    } else if (_selectedFilter == "Custom Date" && _customRange != null) {
      _filteredLogs = logs.where((log) =>
          log.dateTime.isAfter(_customRange!.start.subtract(const Duration(seconds: 1))) &&
          log.dateTime.isBefore(_customRange!.end.add(const Duration(days: 1)))).toList();
    } else {
      _filteredLogs = logs.toList();
    }
  }

  Widget _metricSmallCard(String label, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: AppTheme.cardDecoration(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: AppTheme.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyChartCard(List<Map<String, dynamic>> weeklyData, double avgWeeklyRate, String highestDay, double highestRate) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "WEEKLY ATTENDANCE",
            style: TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: weeklyData.map((data) {
              final rate = data['rate'] as double;
              return Column(
                children: [
                  Text(
                    "${rate.toStringAsFixed(0)}%",
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Container(
                        height: 70,
                        width: 12,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      Container(
                        height: 70 * (rate / 100),
                        width: 12,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF818CF8), Color(0xFF4F46E5)],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data['day'],
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          const Divider(color: Colors.white30, height: 1),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildChartSummaryItem("Average Attendance", "${avgWeeklyRate.toStringAsFixed(0)}%", const Color(0xFF4F46E5)),
              Container(width: 1.5, height: 24, color: Colors.white24),
              _buildChartSummaryItem("Highest Rate Day", "$highestDay (${highestRate.toStringAsFixed(0)}%)", const Color(0xFF10B981)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartSummaryItem(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: TextStyle(
            color: AppTheme.textSecondary.withValues(alpha: 0.8),
            fontSize: 8,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }

  Widget _buildReportFilterCard(int present, int absent, double rate) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "DASHBOARD REPORT",
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.0,
                ),
              ),
              DropdownButton<String>(
                value: _selectedFilter,
                dropdownColor: Colors.white,
                underline: const SizedBox(),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: AppTheme.textSecondary, size: 18),
                style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 12),
                onChanged: (String? val) async {
                  if (val == null) return;
                  if (val == "Custom Date") {
                    final picked = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime.now().subtract(const Duration(days: 365)),
                      lastDate: DateTime.now().add(const Duration(days: 30)),
                    );
                    if (picked != null) {
                      setState(() {
                        _selectedFilter = val;
                        _customRange = picked;
                      });
                    }
                  } else {
                    setState(() {
                      _selectedFilter = val;
                      _customRange = null;
                    });
                  }
                },
                items: ["Today", "Yesterday", "This Week", "Custom Date"]
                    .map((item) => DropdownMenuItem(
                          value: item,
                          child: Text(item),
                        ))
                    .toList(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AttendanceReportScreen()));
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.5)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Present / Absent Status", style: TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            _statusBadge("Present: $present", const Color(0xFF10B981)),
                            const SizedBox(width: 8),
                            _statusBadge("Absent: $absent", const Color(0xFFEF4444)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios_rounded, color: AppTheme.textSecondary, size: 12),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w900),
      ),
    );
  }

  Widget _buildRecentAttendanceList(RecognitionController controller) {
    // Generate the last 5 days
    final now = DateTime.now();
    final formatter = DateFormat('dd MMM');

    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final date = now.subtract(const Duration(days: 1) * index);
          final label = formatter.format(date);

          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFilter = "Custom Date";
                  _customRange = DateTimeRange(start: date, end: date);
                });
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: Alignment.center,
                decoration: AppTheme.cardDecoration(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
