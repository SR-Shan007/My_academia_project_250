import 'package:cloud_firestore/cloud_firestore.dart';

class RoutineModel {
  const RoutineModel({
    required this.id,
    required this.courseId,
    required this.teacherId,
    required this.semesterId,
    this.batch = '',
    this.dayOfWeek,
    this.date,
    required this.startTime,
    required this.endTime,
    required this.room,
    this.published = false,
    required this.createdBy,
  });

  final String id;
  final String courseId;
  final String teacherId;
  final String semesterId;
  final String batch;
  final int? dayOfWeek; // 1 (Mon) .. 7 (Sun)
  final DateTime? date; // one-off class date
  final String startTime; // "HH:mm"
  final String endTime; // "HH:mm"
  final String room;
  final bool published;
  final String createdBy;

  bool get isWeekly => dayOfWeek != null;

  factory RoutineModel.fromMap(String id, Map<String, dynamic> map) {
    final rawDate = map['date'];
    final rawDay = map['dayOfWeek'];

    return RoutineModel(
      id: id,
      courseId: (map['courseId'] as String? ?? '').trim(),
      teacherId: (map['teacherId'] as String? ?? '').trim(),
      semesterId: (map['semesterId'] as String? ?? '').trim(),
      batch: (map['batch'] as String? ?? '').trim(),
      dayOfWeek: rawDay is num ? rawDay.toInt() : null,
      date: rawDate is Timestamp ? rawDate.toDate() : null,
      startTime: (map['startTime'] as String? ?? '09:00').trim(),
      endTime: (map['endTime'] as String? ?? '10:00').trim(),
      room: (map['room'] as String? ?? '').trim(),
      published: map['published'] as bool? ?? false,
      createdBy: (map['createdBy'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId.trim(),
      'teacherId': teacherId.trim(),
      'semesterId': semesterId.trim(),
      'batch': batch.trim(),
      'dayOfWeek': dayOfWeek,
      'date': date != null ? Timestamp.fromDate(date!) : null,
      'startTime': startTime.trim(),
      'endTime': endTime.trim(),
      'room': room.trim(),
      'published': published,
      'createdBy': createdBy.trim(),
    };
  }

  /// Computes the next upcoming DateTime occurrence from [from].
  DateTime? nextOccurrence(DateTime from) {
    final parts = startTime.split(':');
    final hour = parts.length == 2 ? (int.tryParse(parts[0]) ?? 9) : 9;
    final minute = parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0;

    if (date != null) {
      final dt = DateTime(date!.year, date!.month, date!.day, hour, minute);
      final startOfToday = DateTime(from.year, from.month, from.day);
      return dt.isBefore(startOfToday) ? null : dt;
    }

    if (dayOfWeek == null) return null;
    final today = DateTime(from.year, from.month, from.day);
    final diff = (dayOfWeek! - today.weekday + 7) % 7;
    var candidate = today.add(Duration(days: diff));
    candidate = DateTime(
      candidate.year,
      candidate.month,
      candidate.day,
      hour,
      minute,
    );
    if (candidate.isBefore(from)) {
      candidate = candidate.add(const Duration(days: 7));
    }
    return candidate;
  }
}
