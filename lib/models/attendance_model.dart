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
  final Map<String, bool> records;
  final String takenBy;

  static String docId(String courseId, String date) => '${courseId}_$date';

  int get presentCount => records.values.where((present) => present).length;
  int get totalCount => records.length;

  factory AttendanceModel.fromMap(String id, Map<String, dynamic> map) {
    final rawRecords = map['records'];
    final parsed = <String, bool>{};
    if (rawRecords is Map) {
      for (final entry in rawRecords.entries) {
        parsed[entry.key.toString()] = entry.value == true;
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
