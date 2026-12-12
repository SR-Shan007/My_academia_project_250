import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.active = true,
    this.phone = '',
    this.department = '',
    required this.createdAt,
    this.lastNotificationsReadAt,
    this.studentId,
    this.batch,
    this.deptCode,
    this.roll,
    this.teacherCode,
    this.designation,
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final bool active;
  final String phone;
  final String department;
  final DateTime createdAt;
  final DateTime? lastNotificationsReadAt;

  // Student-only fields (parsed from 10-digit @student.sust.edu local part)
  final String? studentId;
  final String? batch;
  final String? deptCode;
  final String? roll;

  // Teacher-only fields
  final String? teacherCode;
  final String? designation;

  bool get isAdmin => role == AppRoles.admin;
  bool get isTeacher => role == AppRoles.teacher;
  bool get isStudent => role == AppRoles.student;

  factory UserModel.fromMap(String uid, Map<String, dynamic> map) {
    final rawCreatedAt = map['createdAt'];
    final createdAt =
        rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : DateTime.now();
    final rawReadAt = map['lastNotificationsReadAt'];
    final readAt = rawReadAt is Timestamp ? rawReadAt.toDate() : null;

    return UserModel(
      uid: uid,
      name: (map['name'] as String? ?? '').trim(),
      email: (map['email'] as String? ?? '').trim().toLowerCase(),
      role: (map['role'] as String? ?? AppRoles.student).trim(),
      active: map['active'] as bool? ?? true,
      phone: (map['phone'] as String? ?? '').trim(),
      department: (map['department'] as String? ?? '').trim(),
      createdAt: createdAt,
      lastNotificationsReadAt: readAt,
      studentId: _opt(map['studentId'] as String?),
      batch: _opt(map['batch'] as String?),
      deptCode: _opt(map['deptCode'] as String?),
      roll: _opt(map['roll'] as String?),
      teacherCode: _opt(map['teacherCode'] as String?),
      designation: _opt(map['designation'] as String?),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'role': role,
      'active': active,
      'phone': phone.trim(),
      'department': department.trim(),
      'createdAt': Timestamp.fromDate(createdAt),
      if (lastNotificationsReadAt != null)
        'lastNotificationsReadAt': Timestamp.fromDate(lastNotificationsReadAt!),
      if (studentId != null && studentId!.trim().isNotEmpty)
        'studentId': studentId!.trim(),
      if (batch != null && batch!.trim().isNotEmpty) 'batch': batch!.trim(),
      if (deptCode != null && deptCode!.trim().isNotEmpty)
        'deptCode': deptCode!.trim(),
      if (roll != null && roll!.trim().isNotEmpty) 'roll': roll!.trim(),
      if (teacherCode != null && teacherCode!.trim().isNotEmpty)
        'teacherCode': teacherCode!.trim(),
      if (designation != null && designation!.trim().isNotEmpty)
        'designation': designation!.trim(),
    };
  }

  static String? _opt(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  /// Sorts students by studentId ascending (falling back to name).
  static int compareByStudentId(UserModel a, UserModel b) {
    final idA = (a.studentId ?? '').trim();
    final idB = (b.studentId ?? '').trim();
    if (idA.isNotEmpty && idB.isNotEmpty) {
      final cmp = idA.compareTo(idB);
      if (cmp != 0) return cmp;
    } else if (idA.isNotEmpty) {
      return -1;
    } else if (idB.isNotEmpty) {
      return 1;
    }
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }
}
