import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../models/assignment_model.dart';
import '../models/submission_model.dart';
import 'activity_service.dart';
import 'notification_service.dart';

class AssignmentService {
  AssignmentService({
    FirebaseFirestore? firestore,
    NotificationService? notificationService,
    ActivityService? activityService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _notificationService = notificationService ?? NotificationService(),
        _activityService = activityService ?? ActivityService();

  final FirebaseFirestore _firestore;
  final NotificationService _notificationService;
  final ActivityService _activityService;

  CollectionReference<Map<String, dynamic>> get _assignments =>
      _firestore.collection(AppCollections.assignments);

  CollectionReference<Map<String, dynamic>> get _submissions =>
      _firestore.collection(AppCollections.submissions);

  Stream<List<AssignmentModel>> watchAllAssignments() {
    return _assignments.orderBy('deadline').snapshots().map(
          (snap) => snap.docs
              .map((doc) => AssignmentModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<AssignmentModel>> watchCourseAssignments(String courseId) {
    return _assignments
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => AssignmentModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.deadline.compareTo(b.deadline));
      return list;
    });
  }

  /// Streams assignments across up to N courses (chunking `whereIn` by 30).
  Stream<List<AssignmentModel>> watchAssignmentsForCourses(
    List<String> courseIds,
  ) {
    final unique = courseIds.toSet().toList();
    if (unique.isEmpty) return Stream.value(const <AssignmentModel>[]);

    if (unique.length <= 30) {
      return _assignments
          .where('courseId', whereIn: unique)
          .snapshots()
          .map((snap) {
        final list = snap.docs
            .map((doc) => AssignmentModel.fromMap(doc.id, doc.data()))
            .toList();
        list.sort((a, b) => a.deadline.compareTo(b.deadline));
        return list;
      });
    }

    final chunks = <List<String>>[];
    for (var i = 0; i < unique.length; i += 30) {
      final end = (i + 30 < unique.length) ? i + 30 : unique.length;
      chunks.add(unique.sublist(i, end));
    }

    final controller = StreamController<List<AssignmentModel>>();
    final latest = <int, List<AssignmentModel>>{};
    final subs = <StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>[];

    for (var i = 0; i < chunks.length; i++) {
      final sub = _assignments
          .where('courseId', whereIn: chunks[i])
          .snapshots()
          .listen(
            (snap) {
              latest[i] = snap.docs
                  .map((doc) => AssignmentModel.fromMap(doc.id, doc.data()))
                  .toList();
              final merged = latest.values.expand((e) => e).toList()
                ..sort((a, b) => a.deadline.compareTo(b.deadline));
              if (!controller.isClosed) controller.add(merged);
            },
            onError: (Object error, StackTrace stack) {
              if (!controller.isClosed) controller.addError(error, stack);
            },
          );
      subs.add(sub);
    }

    controller.onCancel = () async {
      for (final sub in subs) {
        await sub.cancel();
      }
      await controller.close();
    };
    return controller.stream;
  }

  Future<void> createAssignment(
    AssignmentModel assignment, {
    required String courseCode,
  }) async {
    await _assignments.add(assignment.toMap());
    await _notificationService.send(
      title: 'New Assignment: $courseCode',
      body:
          '${assignment.title} — due ${AppUtils.formatDateTime(assignment.deadline)}.',
      type: 'assignment',
      audienceRole: AppRoles.student,
      courseId: assignment.courseId,
    );
    await _activityService.log(
      message: 'Created assignment "${assignment.title}" for $courseCode',
      actorId: assignment.createdBy,
      type: 'assignment',
    );
  }

  Future<void> updateAssignment(AssignmentModel assignment) async {
    await _assignments.doc(assignment.id).update(assignment.toMap());
  }

  Future<void> deleteAssignment(String assignmentId) async {
    await _assignments.doc(assignmentId).delete();
  }

  Stream<List<SubmissionModel>> watchSubmissionsForAssignment(
    String assignmentId,
  ) {
    return _submissions
        .where('assignmentId', isEqualTo: assignmentId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => SubmissionModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
      return list;
    });
  }

  Stream<List<SubmissionModel>> watchStudentSubmissions(String studentId) {
    return _submissions
        .where('studentId', isEqualTo: studentId)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => SubmissionModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> submitAssignment(SubmissionModel submission) async {
    final id =
        SubmissionModel.docId(submission.assignmentId, submission.studentId);
    await _submissions.doc(id).set(submission.toMap());
  }
}
