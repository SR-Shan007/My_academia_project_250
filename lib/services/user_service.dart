import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/user_model.dart';

class UserService {
  UserService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(AppCollections.users);

  Stream<UserModel?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return UserModel.fromMap(snapshot.id, data);
    });
  }

  Future<UserModel?> getUser(String uid) async {
    final snapshot = await _users.doc(uid).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return UserModel.fromMap(snapshot.id, data);
  }

  /// Creates the verified user's profile document after email verification.
  Future<void> createUserDoc(UserModel user) async {
    await _users.doc(user.uid).set(user.toMap());
  }

  /// Self profile edit: only name and phone are permitted by Firestore rules.
  Future<void> updateOwnProfile({
    required String uid,
    required String name,
    required String phone,
  }) async {
    await _users.doc(uid).update({
      'name': name.trim(),
      'phone': phone.trim(),
    });
  }

  Future<void> markNotificationsRead(String uid) async {
    await _users.doc(uid).update({
      'lastNotificationsReadAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  /// Admin update of user details (department, phone, teacherCode, designation, etc.).
  Future<void> updateUserAsAdmin({
    required String uid,
    required Map<String, dynamic> fields,
  }) async {
    await _users.doc(uid).update(fields);
  }

  Future<void> setUserActive({
    required String uid,
    required bool active,
  }) async {
    await _users.doc(uid).update({'active': active});
  }

  Stream<List<UserModel>> watchAllUsers() {
    return _users.orderBy('name').snapshots().map(
          (snap) => snap.docs
              .map((doc) => UserModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<UserModel>> watchUsersByRole(String role) {
    return _users.where('role', isEqualTo: role).snapshots().map((snap) {
      final list = snap.docs
          .map((doc) => UserModel.fromMap(doc.id, doc.data()))
          .toList();
      if (role == AppRoles.student) {
        list.sort(UserModel.compareByStudentId);
      } else {
        list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      }
      return list;
    });
  }

  Future<List<UserModel>> getStudentsByBatch(String batch) async {
    final snap = await _users
        .where('role', isEqualTo: AppRoles.student)
        .where('batch', isEqualTo: batch.trim())
        .get();
    final list = snap.docs
        .map((doc) => UserModel.fromMap(doc.id, doc.data()))
        .where((u) => u.active)
        .toList();
    list.sort(UserModel.compareByStudentId);
    return list;
  }
}
