import '../core/constants.dart';

class AttendanceModel {
  const AttendanceModel({
    required this.id,
    required this.courseId,
    required this.date,
    required this.records,
    required this.takenBy,
  });

  final String id;
  final String courseId;
  final String date; // yyyy-MM-dd
  final Map<String, String> records; // studentId -> present | absent | leave
  final String takenBy;

  static String docId(String courseId, String date) => '${courseId}_$date';

  int get presentCount =>
      records.values.where((v) => v == AttendanceStatus.present).length;

  int get absentCount =>
      records.values.where((v) => v == AttendanceStatus.absent).length;

  int get leaveCount =>
      records.values.where((v) => v == AttendanceStatus.leave).length;

  int get totalCount => records.length;

  factory AttendanceModel.fromMap(String id, Map<String, dynamic> map) {
    final rawRecords = map['records'];
    final parsed = <String, String>{};
    if (rawRecords is Map) {
      for (final entry in rawRecords.entries) {
        final raw = entry.value;
        if (raw is bool) {
          parsed[entry.key.toString()] =
              raw ? AttendanceStatus.present : AttendanceStatus.absent;
        } else {
          final status = raw.toString().trim();
          parsed[entry.key.toString()] = AttendanceStatus.all.contains(status)
              ? status
              : AttendanceStatus.absent;
        }
      }
    }

    return AttendanceModel(
      id: id,
      courseId: (map['courseId'] as String? ?? '').trim(),
      date: (map['date'] as String? ?? '').trim(),
      records: parsed,
      takenBy: (map['takenBy'] as String? ?? '').trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId.trim(),
      'date': date.trim(),
      'records': records,
      'takenBy': takenBy.trim(),
    };
  }
}
