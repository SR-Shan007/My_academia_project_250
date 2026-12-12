import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../core/grading.dart';
import '../models/result_model.dart';
import 'activity_service.dart';
import 'notification_service.dart';

class ResultService {
  ResultService({
    FirebaseFirestore? firestore,
    NotificationService? notificationService,
    ActivityService? activityService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _notificationService = notificationService ?? NotificationService(),
        _activityService = activityService ?? ActivityService();

  final FirebaseFirestore _firestore;
  final NotificationService _notificationService;
  final ActivityService _activityService;

  CollectionReference<Map<String, dynamic>> get _results =>
      _firestore.collection(AppCollections.results);

  Stream<List<ResultModel>> watchCourseResults(String courseId) {
    return _results
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ResultModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<ResultModel>> watchAllResults() {
    return _results.snapshots().map(
          (snap) => snap.docs
              .map((doc) => ResultModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Student-safe query: matches Firestore rule (own studentId + status == published).
  Stream<List<ResultModel>> watchStudentPublishedResults(String studentId) {
    return _results
        .where('studentId', isEqualTo: studentId)
        .where('status', isEqualTo: ResultStatus.published)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ResultModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Teacher saves draft or submits marks for admin approval.
  Future<void> saveTeacherResult({
    required String courseId,
    required String courseCode,
    required String studentId,
    required String semesterId,
    required String teacherUid,
    double? assignment,
    double? classTest,
    double? midterm,
    double? finalExam,
    required bool submitForApproval,
  }) async {
    final outcome = Grading.evaluate(
      assignment: assignment,
      classTest: classTest,
      midterm: midterm,
      finalExam: finalExam,
    );
    final status =
        submitForApproval ? ResultStatus.submitted : ResultStatus.draft;
    final id = ResultModel.docId(courseId, studentId);
    final model = ResultModel(
      id: id,
      courseId: courseId,
      studentId: studentId,
      semesterId: semesterId,
      assignment: assignment,
      classTest: classTest,
      midterm: midterm,
      finalExam: finalExam,
      total: outcome.total,
      grade: outcome.grade,
      gradePoint: outcome.gradePoint,
      status: status,
      rejectionNote: null,
      updatedBy: teacherUid,
      updatedAt: DateTime.now(),
    );
    await _results.doc(id).set(model.toMap());

    if (submitForApproval) {
      await _notificationService.send(
        title: 'Results Submitted: $courseCode',
        body: 'Marks for $courseCode were submitted for admin review.',
        type: 'result',
        audienceRole: AppRoles.admin,
        courseId: courseId,
      );
      await _activityService.log(
        message: 'Submitted result for $courseCode',
        actorId: teacherUid,
        type: 'result',
      );
    }
  }

  /// Admin saves marks directly with status (draft, approved, or published).
  Future<void> saveAdminResult({
    required String courseId,
    required String courseCode,
    required String studentId,
    required String semesterId,
    required String adminUid,
    double? assignment,
    double? classTest,
    double? midterm,
    double? finalExam,
    required String status,
  }) async {
    final outcome = Grading.evaluate(
      assignment: assignment,
      classTest: classTest,
      midterm: midterm,
      finalExam: finalExam,
    );
    final id = ResultModel.docId(courseId, studentId);
    final model = ResultModel(
      id: id,
      courseId: courseId,
      studentId: studentId,
      semesterId: semesterId,
      assignment: assignment,
      classTest: classTest,
      midterm: midterm,
      finalExam: finalExam,
      total: outcome.total,
      grade: outcome.grade,
      gradePoint: outcome.gradePoint,
      status: status,
      rejectionNote: null,
      updatedBy: adminUid,
      updatedAt: DateTime.now(),
    );
    await _results.doc(id).set(model.toMap());

    if (status == ResultStatus.published) {
      await _notificationService.send(
        title: 'Result Published: $courseCode',
        body: 'Your result for $courseCode (${outcome.grade}) is now published.',
        type: 'result',
        audienceRole: AppRoles.student,
        courseId: courseId,
        userId: studentId,
      );
    }

    await _activityService.log(
      message: 'Saved $courseCode result ($status)',
      actorId: adminUid,
      type: 'result',
    );
  }

  /// Admin approves, rejects (with note), publishes, or unpublishes a result.
  Future<void> updateStatusAsAdmin({
    required ResultModel result,
    required String newStatus,
    required String adminUid,
    required String courseCode,
    String? rejectionNote,
  }) async {
    await _results.doc(result.id).update({
      'status': newStatus,
      'rejectionNote':
          newStatus == ResultStatus.rejected ? (rejectionNote ?? '').trim() : null,
      'updatedBy': adminUid,
      'updatedAt': Timestamp.fromDate(DateTime.now()),
    });

    if (newStatus == ResultStatus.published) {
      await _notificationService.send(
        title: 'Result Published: $courseCode',
        body: 'Your result for $courseCode (${result.grade}) is now published.',
        type: 'result',
        audienceRole: AppRoles.student,
        courseId: result.courseId,
        userId: result.studentId,
      );
    }

    await _activityService.log(
      message: 'Marked $courseCode result as $newStatus',
      actorId: adminUid,
      type: 'result',
    );
  }

  /// Batch-saves teacher marks for a course (draft or submitted for approval).
  Future<void> saveTeacherResultsBatch({
    required String courseId,
    required String courseCode,
    required String semesterId,
    required String teacherUid,
    required List<ResultMarkInput> entries,
    required bool submitForApproval,
  }) async {
    if (entries.isEmpty) return;
    final status =
        submitForApproval ? ResultStatus.submitted : ResultStatus.draft;
    final batch = _firestore.batch();
    final now = DateTime.now();

    for (final entry in entries) {
      final outcome = Grading.evaluate(
        assignment: entry.assignment,
        classTest: entry.classTest,
        midterm: entry.midterm,
        finalExam: entry.finalExam,
      );
      final id = ResultModel.docId(courseId, entry.studentId);
      final model = ResultModel(
        id: id,
        courseId: courseId,
        studentId: entry.studentId,
        semesterId: semesterId,
        assignment: entry.assignment,
        classTest: entry.classTest,
        midterm: entry.midterm,
        finalExam: entry.finalExam,
        total: outcome.total,
        grade: outcome.grade,
        gradePoint: outcome.gradePoint,
        status: status,
        rejectionNote: null,
        updatedBy: teacherUid,
        updatedAt: now,
      );
      batch.set(_results.doc(id), model.toMap());
    }

    await batch.commit();

    if (submitForApproval) {
      await _notificationService.send(
        title: 'Results Submitted: $courseCode',
        body:
            'Marks for $courseCode (${entries.length} students) were submitted for admin review.',
        type: 'result',
        audienceRole: AppRoles.admin,
        courseId: courseId,
      );
      await _activityService.log(
        message: 'Submitted results for $courseCode (${entries.length} students)',
        actorId: teacherUid,
        type: 'result',
      );
    }
  }

  /// Batch-saves admin marks for a course directly in [status] (draft, approved, published).
  Future<void> saveAdminResultsBatch({
    required String courseId,
    required String courseCode,
    required String semesterId,
    required String adminUid,
    required List<ResultMarkInput> entries,
    required String status,
  }) async {
    if (entries.isEmpty) return;
    final batch = _firestore.batch();
    final now = DateTime.now();

    for (final entry in entries) {
      final outcome = Grading.evaluate(
        assignment: entry.assignment,
        classTest: entry.classTest,
        midterm: entry.midterm,
        finalExam: entry.finalExam,
      );
      final id = ResultModel.docId(courseId, entry.studentId);
      final model = ResultModel(
        id: id,
        courseId: courseId,
        studentId: entry.studentId,
        semesterId: semesterId,
        assignment: entry.assignment,
        classTest: entry.classTest,
        midterm: entry.midterm,
        finalExam: entry.finalExam,
        total: outcome.total,
        grade: outcome.grade,
        gradePoint: outcome.gradePoint,
        status: status,
        rejectionNote: null,
        updatedBy: adminUid,
        updatedAt: now,
      );
      batch.set(_results.doc(id), model.toMap());
    }

    await batch.commit();

    if (status == ResultStatus.published) {
      await _notificationService.send(
        title: 'Results Published: $courseCode',
        body: 'Your results for $courseCode are now published.',
        type: 'result',
        audienceRole: AppRoles.student,
        courseId: courseId,
      );
    }

    await _activityService.log(
      message: 'Saved $courseCode results ($status, ${entries.length} students)',
      actorId: adminUid,
      type: 'result',
    );
  }
}

class ResultMarkInput {
  const ResultMarkInput({
    required this.studentId,
    this.assignment,
    this.classTest,
    this.midterm,
    this.finalExam,
  });

  final String studentId;
  final double? assignment;
  final double? classTest;
  final double? midterm;
  final double? finalExam;
}
