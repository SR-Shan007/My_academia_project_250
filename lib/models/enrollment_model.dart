class EnrollmentModel {
  const EnrollmentModel({
    required this.id,
    required this.courseId,
    required this.studentId,
    required this.semesterId,
  });

  final String id;
  final String courseId;
  final String studentId;
  final String semesterId;

  static String docId(String courseId, String studentId) =>
      '${courseId}_$studentId';

  factory EnrollmentModel.fromMap(String id, Map<String, dynamic> map) {
    return EnrollmentModel(
      id: id,
      courseId: (map['courseId'] as String? ?? '').trim(),
      studentId: (map['studentId'] as String? ?? '').trim(),
      semesterId: (map['semesterId'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId.trim(),
      'studentId': studentId.trim(),
      'semesterId': semesterId.trim(),
    };
  }
}
