import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/constants.dart';
import '../firebase_options.dart';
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
    String? batch,
    String? phone,
  }) async {
    final user = UserModel(
      uid: uid,
      name: name.trim(),
      email: email.trim(),
      role: AppRoles.student,
      studentId: studentId,
      department: department,
      batch: batch,
      phone: phone,
      createdAt: DateTime.now(),
    );
    await _users.doc(uid).set(user.toMap());
  }

  /// Creates a new Auth user + Firestore profile without signing out the active Admin.
  Future<void> createUserByAdmin({
    required String name,
    required String email,
    required String password,
    required String role,
    String? studentId,
    String? employeeId,
    String? department,
    String? batch,
    String? designation,
    String? phone,
    String? officeRoom,
  }) async {
    if (!AppRoles.all.contains(role)) {
      throw ArgumentError('Invalid role: $role');
    }

    FirebaseApp? secondaryApp;
    try {
      secondaryApp = await Firebase.initializeApp(
        name: 'adminCreator_${DateTime.now().millisecondsSinceEpoch}',
        options: DefaultFirebaseOptions.currentPlatform,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final newUser = credential.user;
      if (newUser == null) {
        throw StateError('User creation succeeded without a UID.');
      }

      try {
        await newUser.sendEmailVerification();
      } catch (_) {
        // Non-fatal; user can resend from VerifyEmailScreen on first sign in.
      }

      final model = UserModel(
        uid: newUser.uid,
        name: name.trim(),
        email: email.trim(),
        role: role,
        studentId: studentId,
        employeeId: employeeId,
        department: department,
        batch: batch,
        designation: designation,
        phone: phone,
        officeRoom: officeRoom,
        createdAt: DateTime.now(),
      );
      await _users.doc(newUser.uid).set(model.toMap());
      await secondaryAuth.signOut();
    } finally {
      if (secondaryApp != null) {
        await secondaryApp.delete();
      }
    }
  }

  /// Updates editable profile fields for an existing user.
  Future<void> updateUserProfile({
    required String uid,
    required String name,
    String? role,
    String? studentId,
    String? employeeId,
    String? department,
    String? batch,
    String? designation,
    String? phone,
    String? officeRoom,
  }) async {
    if (role != null && !AppRoles.all.contains(role)) {
      throw ArgumentError('Invalid role: $role');
    }

    final payload = <String, dynamic>{
      'name': name.trim(),
      if (role != null) 'role': role,
      'studentId': _emptyToDelete(studentId),
      'employeeId': _emptyToDelete(employeeId),
      'department': _emptyToDelete(department),
      'batch': _emptyToDelete(batch),
      'designation': _emptyToDelete(designation),
      'phone': _emptyToDelete(phone),
      'officeRoom': _emptyToDelete(officeRoom),
    };
    await _users.doc(uid).update(payload);
  }

  Object _emptyToDelete(String? value) {
    final trimmed = (value ?? '').trim();
    return trimmed.isEmpty ? FieldValue.delete() : trimmed;
  }

  /// Live list of all users, ordered by name (used by Admin pages).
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

  /// Deletes a user's Firestore profile and cleans up any student enrollments.
  Future<void> deleteUserProfile(String uid) async {
    final enrollments = await _firestore
        .collection(AppCollections.enrollments)
        .where('studentId', isEqualTo: uid)
        .get();
    final batch = _firestore.batch();
    for (final doc in enrollments.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_users.doc(uid));
    await batch.commit();
  }
}
