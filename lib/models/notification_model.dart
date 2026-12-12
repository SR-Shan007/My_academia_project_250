import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.audienceRole,
    this.semesterId,
    this.courseId,
    this.userId,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final String audienceRole; // student | teacher | admin | all
  final String? semesterId;
  final String? courseId;
  final String? userId;
  final DateTime createdAt;

  factory NotificationModel.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['createdAt'];
    return NotificationModel(
      id: id,
      title: (map['title'] as String? ?? '').trim(),
      body: (map['body'] as String? ?? '').trim(),
      type: (map['type'] as String? ?? 'general').trim(),
      audienceRole: (map['audienceRole'] as String? ?? 'all').trim(),
      semesterId: _opt(map['semesterId'] as String?),
      courseId: _opt(map['courseId'] as String?),
      userId: _opt(map['userId'] as String?),
      createdAt: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title.trim(),
      'body': body.trim(),
      'type': type.trim(),
      'audienceRole': audienceRole.trim(),
      if (semesterId != null && semesterId!.trim().isNotEmpty)
        'semesterId': semesterId!.trim(),
      if (courseId != null && courseId!.trim().isNotEmpty)
        'courseId': courseId!.trim(),
      if (userId != null && userId!.trim().isNotEmpty)
        'userId': userId!.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  static String? _opt(String? v) {
    if (v == null) return null;
    final trimmed = v.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
