import 'package:cloud_firestore/cloud_firestore.dart';

class AssignmentModel {
  const AssignmentModel({
    required this.id,
    required this.courseId,
    required this.title,
    required this.description,
    required this.deadline,
    this.materialLinks = const [],
    required this.createdBy,
    required this.createdAt,
  });

  final String id;
  final String courseId;
  final String title;
  final String description;
  final DateTime deadline;
  final List<String> materialLinks;
  final String createdBy;
  final DateTime createdAt;

  bool get isPastDeadline => DateTime.now().isAfter(deadline);

  factory AssignmentModel.fromMap(String id, Map<String, dynamic> map) {
    final rawDeadline = map['deadline'];
    final rawCreatedAt = map['createdAt'];
    final rawLinks = map['materialLinks'];

    return AssignmentModel(
      id: id,
      courseId: (map['courseId'] as String? ?? '').trim(),
      title: (map['title'] as String? ?? '').trim(),
      description: (map['description'] as String? ?? '').trim(),
      deadline: rawDeadline is Timestamp ? rawDeadline.toDate() : DateTime.now(),
      materialLinks: rawLinks is List
          ? rawLinks.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList()
          : const [],
      createdBy: (map['createdBy'] as String? ?? '').trim(),
      createdAt: rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId.trim(),
      'title': title.trim(),
      'description': description.trim(),
      'deadline': Timestamp.fromDate(deadline),
      'materialLinks': materialLinks,
      'createdBy': createdBy.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
