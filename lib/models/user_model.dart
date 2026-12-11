import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.studentId,
    this.department,
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final String? studentId;
  final String? department;
  final DateTime createdAt;

  bool get isAdmin => role == AppRoles.admin;
  bool get isTeacher => role == AppRoles.teacher;
  bool get isStudent => role == AppRoles.student;

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    final rawCreatedAt = map['createdAt'];
    final createdAt = rawCreatedAt is Timestamp
        ? rawCreatedAt.toDate()
        : DateTime.now();

    return UserModel(
      uid: uid,
      name: (map['name'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim(),
      role: (map['role'] as String? ?? AppRoles.student).trim(),
      studentId: _cleanOptional(map['studentId'] as String?),
      department: _cleanOptional(map['department'] as String?),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'email': email.trim(),
      'role': role,
      if (studentId != null && studentId!.trim().isNotEmpty)
        'studentId': studentId!.trim(),
      if (department != null && department!.trim().isNotEmpty)
        'department': department!.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  static String? _cleanOptional(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
