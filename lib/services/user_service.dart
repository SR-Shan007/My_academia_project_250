import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/user_model.dart';

class UserService {
  UserService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(AppCollections.users);

  /// Live stream of a single user profile document.
  Stream<UserModel?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return UserModel.fromMap(snapshot.id, data);
    });
  }

  /// One-time fetch of a user profile document.
  Future<UserModel?> getUser(String uid) async {
    final snapshot = await _users.doc(uid).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return UserModel.fromMap(snapshot.id, data);
  }

  /// Creates the initial profile for a newly signed-up user.
  /// Always enforces role = "student"; clients can never choose a role.
  Future<void> createStudentProfile({
    required String uid,
    required String name,
    required String email,
    String? studentId,
    String? department,
  }) async {
    final user = UserModel(
      uid: uid,
      name: name.trim(),
      email: email.trim(),
      role: AppRoles.student,
      studentId: studentId,
      department: department,
      createdAt: DateTime.now(),
    );
    await _users.doc(uid).set(user.toMap());
  }

  /// Live list of all users, ordered by name (used by Admin Users page).
  Stream<List<UserModel>> watchAllUsers() {
    return _users.orderBy('name').snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => UserModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Updates another user's role (Admin only, enforced by Firestore rules).
  Future<void> updateUserRole({
    required String uid,
    required String role,
  }) async {
    if (!AppRoles.all.contains(role)) {
      throw ArgumentError('Invalid role: $role');
    }
    await _users.doc(uid).update({'role': role});
  }
}
