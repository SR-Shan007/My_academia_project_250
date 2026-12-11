import 'package:cloud_firestore/cloud_firestore.dart';

class NoticeModel {
  const NoticeModel({
    required this.id,
    required this.title,
    required this.body,
    required this.createdAt,
    this.courseId,
    required this.createdBy,
  });

  final String id;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? courseId;
  final String createdBy;

  bool get isGeneral => courseId == null || courseId!.trim().isEmpty;

  factory NoticeModel.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['createdAt'];
    final createdAt = rawDate is Timestamp ? rawDate.toDate() : DateTime.now();
    final rawCourseId = (map['courseId'] as String? ?? '').trim();

    return NoticeModel(
      id: id,
      title: (map['title'] as String? ?? '').trim(),
      body: (map['body'] as String? ?? '').trim(),
      createdAt: createdAt,
      courseId: rawCourseId.isEmpty ? null : rawCourseId,
      createdBy: (map['createdBy'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title.trim(),
      'body': body.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
      'courseId': (courseId ?? '').trim(),
      'createdBy': createdBy.trim(),
    };
  }
}
