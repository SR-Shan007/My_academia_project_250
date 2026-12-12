import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/course_model.dart';
import 'activity_service.dart';
import 'notification_service.dart';

class CourseService {
  CourseService({
    FirebaseFirestore? firestore,
    NotificationService? notificationService,
    ActivityService? activityService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _notificationService = notificationService ?? NotificationService(),
        _activityService = activityService ?? ActivityService();

  final FirebaseFirestore _firestore;
  final NotificationService _notificationService;
  final ActivityService _activityService;

  CollectionReference<Map<String, dynamic>> get _courses =>
      _firestore.collection(AppCollections.courses);

  Stream<List<CourseModel>> watchAllCourses() {
    return _courses.orderBy('code').snapshots().map(
          (snap) => snap.docs
              .map((doc) => CourseModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<CourseModel>> watchTeacherCourses(String teacherId) {
    return _courses
        .where('teacherId', isEqualTo: teacherId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => CourseModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.code.compareTo(b.code));
      return list;
    });
  }

  Stream<CourseModel?> watchCourse(String courseId) {
    return _courses.doc(courseId).snapshots().map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return CourseModel.fromMap(snap.id, data);
    });
  }

  Future<void> createCourse(CourseModel course, {required String actorId}) async {
    final ref = await _courses.add(course.toMap());
    await _activityService.log(
      message: 'Created course ${course.code} — ${course.name}',
      actorId: actorId,
      type: 'course',
    );
    if (course.teacherId.isNotEmpty && course.teacherId != actorId) {
      await _notificationService.send(
        title: 'Course Assigned',
        body: 'You have been assigned to ${course.code} — ${course.name}.',
        type: 'course',
        audienceRole: AppRoles.teacher,
        courseId: ref.id,
        userId: course.teacherId,
      );
    }
  }

  Future<void> updateCourse(
    CourseModel course, {
    required String actorId,
    String? previousTeacherId,
  }) async {
    await _courses.doc(course.id).update(course.toMap());
    if (previousTeacherId != null &&
        previousTeacherId != course.teacherId &&
        course.teacherId.isNotEmpty) {
      await _notificationService.send(
        title: 'Course Assigned',
        body: 'You have been assigned to ${course.code} — ${course.name}.',
        type: 'course',
        audienceRole: AppRoles.teacher,
        courseId: course.id,
        userId: course.teacherId,
      );
    }
    await _activityService.log(
      message: 'Updated course ${course.code}',
      actorId: actorId,
      type: 'course',
    );
  }

  Future<void> deleteCourse(String courseId, String courseCode, String actorId) async {
    await _courses.doc(courseId).delete();
    await _activityService.log(
      message: 'Deleted course $courseCode',
      actorId: actorId,
      type: 'course',
    );
  }
}
