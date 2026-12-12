class EnrollmentModel {
  const EnrollmentModel({
    required this.id,
    required this.studentId,
    required this.courseId,
    this.grade,
    this.remarks,
  });

  final String id;
  final String studentId;
  final String courseId;
  final String? grade;
  final String? remarks;

  static String docId(String courseId, String studentId) =>
      '${courseId}_$studentId';

  factory EnrollmentModel.fromMap(String id, Map<String, dynamic> map) {
    final rawGrade = (map['grade'] as String? ?? '').trim();
    final rawRemarks = (map['remarks'] as String? ?? '').trim();
    return EnrollmentModel(
      id: id,
      studentId: (map['studentId'] as String? ?? '').trim(),
      courseId: (map['courseId'] as String? ?? '').trim(),
      grade: rawGrade.isEmpty ? null : rawGrade,
      remarks: rawRemarks.isEmpty ? null : rawRemarks,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId.trim(),
      'courseId': courseId.trim(),
      if (grade != null && grade!.trim().isNotEmpty) 'grade': grade!.trim(),
      if (remarks != null && remarks!.trim().isNotEmpty)
        'remarks': remarks!.trim(),
    };
  }
}
