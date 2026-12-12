import 'package:cloud_firestore/cloud_firestore.dart';

class SubmissionModel {
  const SubmissionModel({
    required this.id,
    required this.assignmentId,
    required this.courseId,
    required this.studentId,
    required this.link,
    required this.submittedAt,
    this.note,
  });

  final String id;
  final String assignmentId;
  final String courseId;
  final String studentId;
  final String link;
  final DateTime submittedAt;
  final String? note;

  static String docId(String assignmentId, String studentId) =>
      '${assignmentId}_$studentId';

  factory SubmissionModel.fromMap(String id, Map<String, dynamic> map) {
    final rawSubmittedAt = map['submittedAt'];
    final rawNote = (map['note'] as String? ?? '').trim();

    return SubmissionModel(
      id: id,
      assignmentId: (map['assignmentId'] as String? ?? '').trim(),
      courseId: (map['courseId'] as String? ?? '').trim(),
      studentId: (map['studentId'] as String? ?? '').trim(),
      link: (map['link'] as String? ?? '').trim(),
      submittedAt:
          rawSubmittedAt is Timestamp ? rawSubmittedAt.toDate() : DateTime.now(),
      note: rawNote.isEmpty ? null : rawNote,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'assignmentId': assignmentId.trim(),
      'courseId': courseId.trim(),
      'studentId': studentId.trim(),
      'link': link.trim(),
      'submittedAt': Timestamp.fromDate(submittedAt),
      if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
    };
  }
}
