import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class EventModel {
  const EventModel({
    required this.id,
    required this.courseId,
    required this.type,
    required this.title,
    required this.dateTime,
    this.note,
    required this.createdBy,
  });

  final String id;
  final String courseId;
  final String type;
  final String title;
  final DateTime dateTime;
  final String? note;
  final String createdBy;

  factory EventModel.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['dateTime'];
    final dateTime = rawDate is Timestamp ? rawDate.toDate() : DateTime.now();
    final rawNote = (map['note'] as String? ?? '').trim();

    return EventModel(
      id: id,
      courseId: (map['courseId'] as String? ?? '').trim(),
      type: (map['type'] as String? ?? EventTypes.classSession).trim(),
      title: (map['title'] as String? ?? '').trim(),
      dateTime: dateTime,
      note: rawNote.isEmpty ? null : rawNote,
      createdBy: (map['createdBy'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId.trim(),
      'type': type,
      'title': title.trim(),
      'dateTime': Timestamp.fromDate(dateTime),
      if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
      'createdBy': createdBy.trim(),
    };
  }
}
