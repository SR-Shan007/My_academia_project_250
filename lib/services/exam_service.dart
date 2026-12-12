import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import '../models/exam_model.dart';
import 'activity_service.dart';
import 'notification_service.dart';

class ExamService {
  ExamService({
    FirebaseFirestore? firestore,
    NotificationService? notificationService,
    ActivityService? activityService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _notificationService = notificationService ?? NotificationService(),
        _activityService = activityService ?? ActivityService();

  final FirebaseFirestore _firestore;
  final NotificationService _notificationService;
  final ActivityService _activityService;

  CollectionReference<Map<String, dynamic>> get _exams =>
      _firestore.collection(AppCollections.exams);

  Stream<List<ExamModel>> watchAllExams() {
    return _exams.orderBy('date').snapshots().map(
          (snap) => snap.docs
              .map((doc) => ExamModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<ExamModel>> watchPublishedExams() {
    return _exams.where('published', isEqualTo: true).snapshots().map((snap) {
      final list = snap.docs
          .map((doc) => ExamModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
      return list;
    });
  }

  Future<List<ExamModel>> fetchPublishedExams() async {
    final snap = await _exams.where('published', isEqualTo: true).get();
    final list = snap.docs
        .map((doc) => ExamModel.fromMap(doc.id, doc.data()))
        .toList();
    list.sort((a, b) => a.startDateTime.compareTo(b.startDateTime));
    return list;
  }

  Future<void> createExam(
    ExamModel exam, {
    required String courseCode,
    required String actorId,
  }) async {
    if (exam.published) {
      final batch = _firestore.batch();
      final examRef = _exams.doc();
      batch.set(examRef, exam.toMap());

      final notificationRef =
          _firestore.collection(AppCollections.notifications).doc();
      batch.set(notificationRef, {
        'title': 'Exam Schedule Published',
        'body':
            '$courseCode ${ExamTypes.label(exam.examType)} on ${AppUtils.formatShortDate(exam.date)} '
            '(${exam.startTime}-${exam.endTime}, Room ${exam.room}).',
        'type': 'exam',
        'audienceRole': 'all',
        'semesterId': exam.semesterId,
        'courseId': exam.courseId,
        'userId': null,
        'createdAt': Timestamp.fromDate(DateTime.now()),
      });

      await batch.commit();
    } else {
      await _exams.add(exam.toMap());
    }

    try {
      await _activityService.log(
        message: 'Scheduled ${ExamTypes.label(exam.examType)} for $courseCode',
        actorId: actorId,
        type: 'exam',
      );
    } catch (_) {
      // Activity log is best-effort.
    }
  }

  Future<void> updateExam(
    ExamModel exam, {
    required String courseCode,
    required String actorId,
  }) async {
    await _exams.doc(exam.id).update(exam.toMap());
    if (exam.published) {
      await _notifyExam(exam, courseCode, isUpdate: true);
    }
    await _activityService.log(
      message: 'Updated ${ExamTypes.label(exam.examType)} for $courseCode',
      actorId: actorId,
      type: 'exam',
    );
  }

  Future<void> setPublished({
    required ExamModel exam,
    required bool published,
    required String courseCode,
    required String actorId,
  }) async {
    await _exams.doc(exam.id).update({'published': published});
    if (published) {
      await _notifyExam(exam, courseCode, isUpdate: false);
    }
    await _activityService.log(
      message:
          '${published ? 'Published' : 'Unpublished'} ${ExamTypes.label(exam.examType)} for $courseCode',
      actorId: actorId,
      type: 'exam',
    );
  }

  Future<void> deleteExam(String id) async {
    await _exams.doc(id).delete();
  }

  Future<void> _notifyExam(
    ExamModel exam,
    String courseCode, {
    required bool isUpdate,
  }) async {
    await _notificationService.send(
      title: isUpdate ? 'Exam Schedule Updated' : 'Exam Schedule Published',
      body:
          '$courseCode ${ExamTypes.label(exam.examType)} on ${AppUtils.formatShortDate(exam.date)} '
          '(${exam.startTime}-${exam.endTime}, Room ${exam.room}).',
      type: 'exam',
      audienceRole: 'all',
      semesterId: exam.semesterId,
      courseId: exam.courseId,
    );
  }
}
