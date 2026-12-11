class EnrollmentModel {
  const EnrollmentModel({
    required this.id,
    required this.studentId,
    required this.courseId,
  });

  final String id;
  final String studentId;
  final String courseId;

  static String docId(String courseId, String studentId) =>
      '${courseId}_$studentId';

  factory EnrollmentModel.fromMap(String id, Map<String, dynamic> map) {
    return EnrollmentModel(
      id: id,
      studentId: (map['studentId'] as String? ?? '').trim(),
      courseId: (map['courseId'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId.trim(),
      'courseId': courseId.trim(),
    };
  }
}
