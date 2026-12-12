import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/routine_model.dart';
import 'activity_service.dart';
import 'notification_service.dart';

class RoutineService {
  RoutineService({
    FirebaseFirestore? firestore,
    NotificationService? notificationService,
    ActivityService? activityService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _notificationService = notificationService ?? NotificationService(),
        _activityService = activityService ?? ActivityService();

  final FirebaseFirestore _firestore;
  final NotificationService _notificationService;
  final ActivityService _activityService;

  CollectionReference<Map<String, dynamic>> get _routines =>
      _firestore.collection(AppCollections.routines);

  Stream<List<RoutineModel>> watchAllRoutines() {
    return _routines.snapshots().map((snap) {
      final list = snap.docs
          .map((doc) => RoutineModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.startTime.compareTo(b.startTime));
      return list;
    });
  }

  Stream<List<RoutineModel>> watchPublishedRoutines() {
    return _routines
        .where('published', isEqualTo: true)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => RoutineModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.startTime.compareTo(b.startTime));
      return list;
    });
  }

  /// Teacher-scoped published routines query matching Firestore rules.
  Stream<List<RoutineModel>> watchTeacherPublishedRoutines(String teacherUid) {
    return _routines
        .where('published', isEqualTo: true)
        .where('teacherId', isEqualTo: teacherUid)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => RoutineModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.startTime.compareTo(b.startTime));
      return list;
    });
  }

  Future<List<RoutineModel>> fetchPublishedRoutines() async {
    final snap = await _routines.where('published', isEqualTo: true).get();
    final list = snap.docs
        .map((doc) => RoutineModel.fromMap(doc.id, doc.data()))
        .toList();
    list.sort((a, b) => a.startTime.compareTo(b.startTime));
    return list;
  }

  Future<void> createRoutine(RoutineModel routine) async {
    await _routines.add(routine.toMap());
  }

  /// Teacher creates a published one-off extra/makeup class and notifies
  /// students atomically in a single WriteBatch. Activity logging is best-effort.
  Future<void> createTeacherExtraClass(
    RoutineModel routine, {
    required String courseCode,
    required String actorId,
  }) async {
    final dateText = routine.date != null
        ? '${routine.date!.year}-${routine.date!.month.toString().padLeft(2, '0')}-${routine.date!.day.toString().padLeft(2, '0')}'
        : '';

    final batch = _firestore.batch();
    final routineRef = _routines.doc();
    batch.set(routineRef, routine.toMap());

    final notificationRef =
        _firestore.collection(AppCollections.notifications).doc();
    batch.set(notificationRef, {
      'title': 'Extra Class: $courseCode',
      'body':
          '$courseCode extra class on $dateText (${routine.startTime}-${routine.endTime}, Room ${routine.room}).',
      'type': 'routine',
      'audienceRole': AppRoles.student,
      'semesterId': routine.semesterId,
      'courseId': routine.courseId,
      'userId': null,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    });

    await batch.commit();

    try {
      await _activityService.log(
        message: 'Added extra class for $courseCode ($dateText)',
        actorId: actorId,
        type: 'routine',
      );
    } catch (_) {
      // Activity log is best-effort.
    }
  }

  Future<void> updateRoutine(RoutineModel routine) async {
    await _routines.doc(routine.id).update(routine.toMap());
  }

  Future<void> deleteRoutine(String id) async {
    await _routines.doc(id).delete();
  }

  Future<int> publishSemesterRoutines({
    required String semesterId,
    required String semesterName,
    required String actorId,
  }) async {
    final snap =
        await _routines.where('semesterId', isEqualTo: semesterId).get();
    if (snap.docs.isEmpty) return 0;

    final batch = _firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'published': true});
    }
    await batch.commit();

    await _notificationService.send(
      title: 'Class Routine Published',
      body: 'The class routine for $semesterName has been published.',
      type: 'routine',
      audienceRole: 'all',
      semesterId: semesterId,
    );
    await _activityService.log(
      message: 'Published routine for $semesterName (${snap.docs.length} slots)',
      actorId: actorId,
      type: 'routine',
    );
    return snap.docs.length;
  }
}
