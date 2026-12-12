import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/enrollment_model.dart';
import '../models/user_model.dart';

class EnrollmentService {
  EnrollmentService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _enrollments =>
      _firestore.collection(AppCollections.enrollments);

  Stream<List<EnrollmentModel>> watchAllEnrollments() {
    return _enrollments.snapshots().map(
          (snap) => snap.docs
              .map((doc) => EnrollmentModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<EnrollmentModel>> watchEnrollmentsForCourse(String courseId) {
    return _enrollments
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => EnrollmentModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<EnrollmentModel>> watchEnrollmentsForStudent(String studentId) {
    return _enrollments
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => EnrollmentModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> enrollStudent({
    required String courseId,
    required String studentId,
    required String semesterId,
  }) async {
    final id = EnrollmentModel.docId(courseId, studentId);
    final enrollment = EnrollmentModel(
      id: id,
      courseId: courseId,
      studentId: studentId,
      semesterId: semesterId,
    );
    await _enrollments.doc(id).set(enrollment.toMap());
  }

  /// Enrolls every student in [batchStudents] into [courseId] in a Firestore batch.
  Future<int> enrollWholeBatch({
    required String courseId,
    required String semesterId,
    required List<UserModel> batchStudents,
  }) async {
    if (batchStudents.isEmpty) return 0;
    final batch = _firestore.batch();
    for (final student in batchStudents) {
      final id = EnrollmentModel.docId(courseId, student.uid);
      final enrollment = EnrollmentModel(
        id: id,
        courseId: courseId,
        studentId: student.uid,
        semesterId: semesterId,
      );
      batch.set(_enrollments.doc(id), enrollment.toMap());
    }
    await batch.commit();
    return batchStudents.length;
  }

  Future<void> unenrollStudent({
    required String courseId,
    required String studentId,
  }) async {
    final id = EnrollmentModel.docId(courseId, studentId);
    await _enrollments.doc(id).delete();
  }
}
