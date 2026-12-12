import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class ResultModel {
  const ResultModel({
    required this.id,
    required this.courseId,
    required this.studentId,
    required this.semesterId,
    this.assignment,
    this.classTest,
    this.midterm,
    this.finalExam,
    required this.total,
    required this.grade,
    required this.gradePoint,
    required this.status,
    this.rejectionNote,
    required this.updatedBy,
    required this.updatedAt,
  });

  final String id;
  final String courseId;
  final String studentId;
  final String semesterId;
  final double? assignment;
  final double? classTest;
  final double? midterm;
  final double? finalExam;
  final double total;
  final String grade;
  final double gradePoint;
  final String status; // draft | submitted | approved | rejected | published
  final String? rejectionNote;
  final String updatedBy;
  final DateTime updatedAt;

  static String docId(String courseId, String studentId) =>
      '${courseId}_$studentId';

  bool get isEditableByTeacher =>
      status == ResultStatus.draft || status == ResultStatus.rejected;

  factory ResultModel.fromMap(String id, Map<String, dynamic> map) {
    final rawUpdated = map['updatedAt'];
    final rawNote = (map['rejectionNote'] as String? ?? '').trim();

    return ResultModel(
      id: id,
      courseId: (map['courseId'] as String? ?? '').trim(),
      studentId: (map['studentId'] as String? ?? '').trim(),
      semesterId: (map['semesterId'] as String? ?? '').trim(),
      assignment: _toDouble(map['assignment']),
      classTest: _toDouble(map['classTest']),
      midterm: _toDouble(map['midterm']),
      finalExam: _toDouble(map['finalExam']),
      total: _toDouble(map['total']) ?? 0,
      grade: (map['grade'] as String? ?? 'F').trim(),
      gradePoint: _toDouble(map['gradePoint']) ?? 0,
      status: (map['status'] as String? ?? ResultStatus.draft).trim(),
      rejectionNote: rawNote.isEmpty ? null : rawNote,
      updatedBy: (map['updatedBy'] as String? ?? '').trim(),
      updatedAt:
          rawUpdated is Timestamp ? rawUpdated.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId.trim(),
      'studentId': studentId.trim(),
      'semesterId': semesterId.trim(),
      'assignment': assignment,
      'classTest': classTest,
      'midterm': midterm,
      'finalExam': finalExam,
      'total': total,
      'grade': grade,
      'gradePoint': gradePoint,
      'status': status,
      'rejectionNote': rejectionNote?.trim(),
      'updatedBy': updatedBy.trim(),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  static double? _toDouble(Object? raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }
}
