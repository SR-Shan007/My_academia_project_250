import 'package:cloud_firestore/cloud_firestore.dart';

class ActivityModel {
  const ActivityModel({
    required this.id,
    required this.message,
    required this.actorId,
    required this.type,
    required this.createdAt,
  });

  final String id;
  final String message;
  final String actorId;
  final String type;
  final DateTime createdAt;

  factory ActivityModel.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['createdAt'];
    return ActivityModel(
      id: id,
      message: (map['message'] as String? ?? '').trim(),
      actorId: (map['actorId'] as String? ?? '').trim(),
      type: (map['type'] as String? ?? 'general').trim(),
      createdAt: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'message': message.trim(),
      'actorId': actorId.trim(),
      'type': type.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
