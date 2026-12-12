import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.studentId,
    this.employeeId,
    this.department,
    this.batch,
    this.designation,
    this.phone,
    this.officeRoom,
    required this.createdAt,
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final String? studentId;
  final String? employeeId;
  final String? department;
  final String? batch;
  final String? designation;
  final String? phone;
  final String? officeRoom;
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
      employeeId: _cleanOptional(map['employeeId'] as String?),
      department: _cleanOptional(map['department'] as String?),
      batch: _cleanOptional(map['batch'] as String?),
      designation: _cleanOptional(map['designation'] as String?),
      phone: _cleanOptional(map['phone'] as String?),
      officeRoom: _cleanOptional(map['officeRoom'] as String?),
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
      if (employeeId != null && employeeId!.trim().isNotEmpty)
        'employeeId': employeeId!.trim(),
      if (department != null && department!.trim().isNotEmpty)
        'department': department!.trim(),
      if (batch != null && batch!.trim().isNotEmpty) 'batch': batch!.trim(),
      if (designation != null && designation!.trim().isNotEmpty)
        'designation': designation!.trim(),
      if (phone != null && phone!.trim().isNotEmpty) 'phone': phone!.trim(),
      if (officeRoom != null && officeRoom!.trim().isNotEmpty)
        'officeRoom': officeRoom!.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  static String? _cleanOptional(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
