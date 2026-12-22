class Student {
  /// University ID shown in the UI (student_code from the database, e.g. 20241050).
  final String id;
  final String name;
  final String email;
  final String faculty;
  final String university;

  /// users.user_id in the database (= students.student_id). Use it for API calls.
  final int? userId;
  final String role; // student | professor | admin | service_provider
  final String? department;
  final int? facultyId;
  final int? academicLevel;
  final String? phone;

  Student({
    required this.id,
    required this.name,
    required this.email,
    required this.faculty,
    required this.university,
    this.userId,
    this.role = 'student',
    this.department,
    this.facultyId,
    this.academicLevel,
    this.phone,
  });

  bool get isProfessor => role == 'professor';
  bool get isAdmin => role == 'admin';

  /// Builds a Student from the API /login or /students/{id} response.
  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: (json['student_code'] ?? json['user_id'] ?? '').toString(),
      name: (json['full_name'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      faculty: (json['faculty_name'] ?? '').toString(),
      university: 'جامعة دمنهور',
      userId: json['user_id'] as int?,
      role: (json['role'] ?? 'student').toString(),
      department: json['department_name'] as String?,
      facultyId: json['faculty_id'] as int?,
      academicLevel: json['academic_level'] as int?,
      phone: json['phone'] as String?,
    );
  }
}
