import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/recognition_controller.dart';
import '../models/student.dart';
import '../theme/app_theme.dart';
import 'student_detail_screen.dart';

class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  String _searchQuery = "";
  String _selectedSemester = "All";
  String _selectedSection = "All";

  final List<String> _semesters = ['All', 'Semester 1', 'Semester 2', 'Semester 3', 'Semester 4', 'Semester 5', 'Semester 6', 'Semester 7', 'Semester 8'];
  final List<String> _sections = ['All', 'Section A', 'Section B', 'Section C'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: AppTheme.textPrimary),
        title: const Text('ENROLLED STUDENTS', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, letterSpacing: 1.5, fontSize: 20)),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: Consumer<RecognitionController>(
          builder: (context, controller, _) {
            // Apply filtering logic
            final filteredStudents = controller.students.where((student) {
              final matchesSearch = student.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                  student.rollNumber.toLowerCase().contains(_searchQuery.toLowerCase());
              
              final matchesSemester = _selectedSemester == "All" || student.semester == _selectedSemester;
              final matchesSection = _selectedSection == "All" || student.section == _selectedSection;

              return matchesSearch && matchesSemester && matchesSection;
            }).toList();

            return Column(
              children: [
                // Filters Header Card
                _buildSearchAndFiltersHeader(),

                // Enrolled List
                Expanded(
                  child: filteredStudents.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.people_outline_rounded, color: AppTheme.textSecondary.withValues(alpha: 0.2), size: 64),
                              const SizedBox(height: 16),
                              const Text('No students match search or filters', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          itemCount: filteredStudents.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final student = filteredStudents[index];
                            return Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context, 
                                    MaterialPageRoute(builder: (_) => StudentDetailScreen(student: student)),
                                  );
                                },
                                borderRadius: BorderRadius.circular(24),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                  decoration: AppTheme.cardDecoration(),
                                  child: Row(
                                    children: [
                                      Container(
                                        height: 52,
                                        width: 52,
                                        decoration: BoxDecoration(
                                          color: AppTheme.accentColor.withValues(alpha: 0.3),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: Colors.white, width: 1.5),
                                        ),
                                        child: Center(
                                          child: Text(
                                            student.name[0].toUpperCase(), 
                                            style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, fontSize: 20),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(student.name, style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: -0.2)),
                                            const SizedBox(height: 3),
                                            Text('Roll: ${student.rollNumber}', style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11, fontWeight: FontWeight.bold)),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                _subBadge(student.course),
                                                const SizedBox(width: 6),
                                                _subBadge(student.semester),
                                                const SizedBox(width: 6),
                                                _subBadge(student.section),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Action buttons
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined, color: Color(0xFF4F46E5), size: 20),
                                        onPressed: () => _showEditDialog(context, controller, student),
                                      ),
                                      IconButton(
                                        icon: Icon(Icons.delete_outline_rounded, color: Colors.redAccent.withValues(alpha: 0.8), size: 20),
                                        onPressed: () => _showDeleteConfirmation(context, controller, student.id, student.name),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _subBadge(String text) {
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
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildSearchAndFiltersHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        children: [
          // Search Field
          TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search by student name or roll...',
              hintStyle: const TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.normal),
              prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.textSecondary, size: 20),
              filled: true,
              fillColor: AppTheme.inputBg,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppTheme.accentColor, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Drops Filters
          Row(
            children: [
              Expanded(
                child: _buildHeaderDropdown(
                  value: _selectedSemester,
                  items: _semesters,
                  label: "Semester",
                  onChanged: (val) => setState(() => _selectedSemester = val ?? "All"),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildHeaderDropdown(
                  value: _selectedSection,
                  items: _sections,
                  label: "Section",
                  onChanged: (val) => setState(() => _selectedSection = val ?? "All"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderDropdown({
    required String value,
    required List<String> items,
    required String label,
    required void Function(String?) onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label.toUpperCase(), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppTheme.inputBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              dropdownColor: Colors.white,
              icon: const Icon(Icons.arrow_drop_down_rounded, color: AppTheme.textSecondary),
              style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
              onChanged: onChanged,
              items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
            ),
          ),
        ),
      ],
    );
  }

  void _showEditDialog(BuildContext context, RecognitionController controller, Student student) {
    final nameController = TextEditingController(text: student.name);
    final rollController = TextEditingController(text: student.rollNumber);
    final courseController = TextEditingController(text: student.course);
    final semesterController = TextEditingController(text: student.semester);
    final sectionController = TextEditingController(text: student.section);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: AppTheme.cardBorder, width: 1.5)),
        title: const Text('EDIT STUDENT DETAILS', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, fontSize: 18, letterSpacing: 0.5)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDialogField(nameController, 'Name'),
              const SizedBox(height: 12),
              _buildDialogField(rollController, 'Roll Number'),
              const SizedBox(height: 12),
              _buildDialogField(courseController, 'Course'),
              const SizedBox(height: 12),
              _buildDialogField(semesterController, 'Semester'),
              const SizedBox(height: 12),
              _buildDialogField(sectionController, 'Section'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.isEmpty ||
                  rollController.text.isEmpty ||
                  courseController.text.isEmpty ||
                  semesterController.text.isEmpty ||
                  sectionController.text.isEmpty) return;

              final updated = Student(
                id: student.id,
                name: nameController.text,
                rollNumber: rollController.text,
                course: courseController.text,
                semester: semesterController.text,
                section: sectionController.text,
                embedding: student.embedding,
                createdAt: student.createdAt,
              );

              await controller.updateStudent(updated);
              if (context.mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentColor,
              foregroundColor: AppTheme.accentOnColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: const Text('SAVE', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildDialogField(TextEditingController controller, String label) {
    return TextField(
      controller: controller,
      style: const TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
        filled: true,
        fillColor: AppTheme.inputBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.black12.withValues(alpha: 0.05)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppTheme.accentColor, width: 1.5),
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, RecognitionController controller, String id, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: AppTheme.cardBorder, width: 1.5)),
        title: const Text('REMOVE STUDENT', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w900, letterSpacing: 1, fontSize: 18)),
        content: Text('Delete $name from system records?', style: const TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w500)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.bold)),
          ),
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: ElevatedButton(
              onPressed: () {
                controller.deleteStudent(id);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.badgeErrorBg,
                foregroundColor: AppTheme.badgeErrorText,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('DELETE', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
