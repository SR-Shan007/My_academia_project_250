import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class NoticeModel {
  const NoticeModel({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.audience,
    this.batch,
    this.semesterId,
    this.courseId,
    this.department,
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String category; // general | exam | registration | suspension | departmental
  final String audience; // all_students | all_teachers | batch | semester | course | department
  final String? batch;
  final String? semesterId;
  final String? courseId;
  final String? department;
  final String createdBy;
  final DateTime createdAt;

  factory NoticeModel.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['createdAt'];
    return NoticeModel(
      id: id,
      title: (map['title'] as String? ?? '').trim(),
      body: (map['body'] as String? ?? '').trim(),
      category: (map['category'] as String? ?? NoticeCategories.general).trim(),
      audience:
          (map['audience'] as String? ?? NoticeAudiences.allStudents).trim(),
      batch: _opt(map['batch'] as String?),
      semesterId: _opt(map['semesterId'] as String?),
      courseId: _opt(map['courseId'] as String?),
      department: _opt(map['department'] as String?),
      createdBy: (map['createdBy'] as String? ?? '').trim(),
      createdAt: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title.trim(),
      'body': body.trim(),
      'category': category,
      'audience': audience,
      if (batch != null && batch!.trim().isNotEmpty) 'batch': batch!.trim(),
      if (semesterId != null && semesterId!.trim().isNotEmpty)
        'semesterId': semesterId!.trim(),
      if (courseId != null && courseId!.trim().isNotEmpty)
        'courseId': courseId!.trim(),
      if (department != null && department!.trim().isNotEmpty)
        'department': department!.trim(),
      'createdBy': createdBy.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  static String? _opt(String? v) {
    if (v == null) return null;
    final trimmed = v.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
