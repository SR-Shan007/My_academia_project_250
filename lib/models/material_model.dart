import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class MaterialModel {
  const MaterialModel({
    required this.id,
    required this.courseId,
    required this.type,
    required this.title,
    required this.url,
    required this.addedBy,
    required this.createdAt,
  });

  final String id;
  final String courseId;
  final String type; // slide | note | book | question | classroom | other
  final String title;
  final String url;
  final String addedBy;
  final DateTime createdAt;

  factory MaterialModel.fromMap(String id, Map<String, dynamic> map) {
    final rawCreatedAt = map['createdAt'];
    return MaterialModel(
      id: id,
      courseId: (map['courseId'] as String? ?? '').trim(),
      type: (map['type'] as String? ?? MaterialTypes.other).trim(),
      title: (map['title'] as String? ?? '').trim(),
      url: (map['url'] as String? ?? '').trim(),
      addedBy: (map['addedBy'] as String? ?? '').trim(),
      createdAt:
          rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId.trim(),
      'type': type,
      'title': title.trim(),
      'url': url.trim(),
      'addedBy': addedBy.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
