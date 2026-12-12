import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class ExamModel {
  const ExamModel({
    required this.id,
    required this.courseId,
    required this.semesterId,
    required this.examType,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.room,
    this.published = false,
    required this.createdBy,
  });

  final String id;
  final String courseId;
  final String semesterId;
  final String examType; // classtest | midterm | final
  final DateTime date;
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"
  final String room;
  final bool published;
  final String createdBy;

  DateTime get startDateTime {
    final parts = startTime.split(':');
    final h = parts.length == 2 ? (int.tryParse(parts[0]) ?? 9) : 9;
    final m = parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return DateTime(date.year, date.month, date.day, h, m);
  }

  factory ExamModel.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['date'];
    return ExamModel(
      id: id,
      courseId: (map['courseId'] as String? ?? '').trim(),
      semesterId: (map['semesterId'] as String? ?? '').trim(),
      examType: (map['examType'] as String? ?? ExamTypes.classTest).trim(),
      date: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
      startTime: (map['startTime'] as String? ?? '09:00').trim(),
      endTime: (map['endTime'] as String? ?? '11:00').trim(),
      room: (map['room'] as String? ?? '').trim(),
      published: map['published'] as bool? ?? false,
      createdBy: (map['createdBy'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId.trim(),
      'semesterId': semesterId.trim(),
      'examType': examType,
      'date': Timestamp.fromDate(date),
      'startTime': startTime.trim(),
      'endTime': endTime.trim(),
      'room': room.trim(),
      'published': published,
      'createdBy': createdBy.trim(),
    };
  }
}
