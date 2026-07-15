class Student {
  final String id;
  final String name;
  final String rollNumber;
  final String course;
  final String semester;
  final String section;
  final List<double> embedding;
  final DateTime createdAt;

  Student({
    required this.id,
    required this.name,
    required this.rollNumber,
    required this.course,
    required this.semester,
    required this.section,
    required this.embedding,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'rollNumber': rollNumber,
      'course': course,
      'semester': semester,
      'section': section,
      'embedding': embedding,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Student.fromMap(Map<String, dynamic> map) {
    return Student(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      rollNumber: map['rollNumber'] ?? '',
      course: map['course'] ?? '',
      semester: map['semester'] ?? '',
      section: map['section'] ?? '',
      embedding: (map['embedding'] as List<dynamic>?)?.map((e) => (e as num).toDouble()).toList() ?? [],
      createdAt: DateTime.parse(map['createdAt'] ?? DateTime.now().toIso8601String()),
    );
  }
}
