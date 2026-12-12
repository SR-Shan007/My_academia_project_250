import 'package:cloud_firestore/cloud_firestore.dart';

class SemesterModel {
  const SemesterModel({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
  });

  final String id;
  final String name;
  final DateTime startDate;
  final DateTime endDate;

  factory SemesterModel.fromMap(String id, Map<String, dynamic> map) {
    final rawStart = map['startDate'];
    final rawEnd = map['endDate'];
    return SemesterModel(
      id: id,
      name: (map['name'] as String? ?? '').trim(),
      startDate: rawStart is Timestamp ? rawStart.toDate() : DateTime.now(),
      endDate: rawEnd is Timestamp
          ? rawEnd.toDate()
          : DateTime.now().add(const Duration(days: 120)),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
    };
  }
}
