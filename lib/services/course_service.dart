import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/course_model.dart';
import '../models/enrollment_model.dart';

class CourseService {
  CourseService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _courses =>
      _firestore.collection(AppCollections.courses);

  CollectionReference<Map<String, dynamic>> get _enrollments =>
      _firestore.collection(AppCollections.enrollments);

  Stream<List<CourseModel>> watchAllCourses() {
    return _courses.orderBy('code').snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => CourseModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<CourseModel>> watchTeacherCourses(String teacherId) {
    return _courses
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => CourseModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.code.compareTo(b.code));
      return list;
    });
  }

  Stream<CourseModel?> watchCourse(String courseId) {
    return _courses.doc(courseId).snapshots().map((snapshot) {
      final data = snapshot.data();
      if (!snapshot.exists || data == null) return null;
      return CourseModel.fromMap(snapshot.id, data);
    });
  }

  Future<Map<String, CourseModel>> getCoursesMap() async {
    final snapshot = await _courses.get();
    return {
      for (final doc in snapshot.docs)
        doc.id: CourseModel.fromMap(doc.id, doc.data()),
    };
  }

  Future<String> createCourse(CourseModel course) async {
    final ref = await _courses.add(course.toMap());
    return ref.id;
  }

  Future<void> updateCourse(CourseModel course) async {
    await _courses.doc(course.id).update(course.toMap());
  }

  Future<void> deleteCourse(String courseId) async {
    await _courses.doc(courseId).delete();
  }

  /// Updates course materials, classroom code, and result URL.
  Future<void> updateTeacherCourseDetails({
    required String courseId,
    required String classroomCode,
    required String resultUrl,
    required List<CourseMaterial> materials,
  }) async {
    await _courses.doc(courseId).update({
      'classroomCode': classroomCode.trim(),
      'resultUrl': resultUrl.trim(),
      'materials': materials.map((m) => m.toMap()).toList(),
    });
  }

  /// Updates only the result URL for a course.
  Future<void> updateCourseResultUrl({
    required String courseId,
    required String resultUrl,
  }) async {
    await _courses.doc(courseId).update({
      'resultUrl': resultUrl.trim(),
    });
  }

  Stream<List<EnrollmentModel>> watchEnrollmentsForCourse(String courseId) {
    return _enrollments
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => EnrollmentModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<EnrollmentModel>> watchEnrollmentsForStudent(String studentId) {
    return _enrollments
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => EnrollmentModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> enrollStudent({
    required String courseId,
    required String studentId,
    String? grade,
    String? remarks,
  }) async {
    final id = EnrollmentModel.docId(courseId, studentId);
    final enrollment = EnrollmentModel(
      id: id,
      studentId: studentId,
      courseId: courseId,
      grade: grade,
      remarks: remarks,
    );
    await _enrollments.doc(id).set(enrollment.toMap());
  }

  Future<void> updateEnrollmentResult({
    required String courseId,
    required String studentId,
    String? grade,
    String? remarks,
  }) async {
    final id = EnrollmentModel.docId(courseId, studentId);
    final trimmedGrade = (grade ?? '').trim();
    final trimmedRemarks = (remarks ?? '').trim();
    await _enrollments.doc(id).set(
      {
        'studentId': studentId.trim(),
        'courseId': courseId.trim(),
        'grade': trimmedGrade.isEmpty ? FieldValue.delete() : trimmedGrade,
        'remarks':
            trimmedRemarks.isEmpty ? FieldValue.delete() : trimmedRemarks,
      },
      SetOptions(merge: true),
    );
  }

  Future<void> unenrollStudent({
    required String courseId,
    required String studentId,
  }) async {
    final id = EnrollmentModel.docId(courseId, studentId);
    await _enrollments.doc(id).delete();
  }
}
