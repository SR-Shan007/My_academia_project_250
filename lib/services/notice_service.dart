import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/notice_model.dart';
import '../models/user_model.dart';
import 'activity_service.dart';
import 'notification_service.dart';

class NoticeService {
  NoticeService({
    FirebaseFirestore? firestore,
    NotificationService? notificationService,
    ActivityService? activityService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _notificationService = notificationService ?? NotificationService(),
        _activityService = activityService ?? ActivityService();

  final FirebaseFirestore _firestore;
  final NotificationService _notificationService;
  final ActivityService _activityService;

  CollectionReference<Map<String, dynamic>> get _notices =>
      _firestore.collection(AppCollections.notices);

  Stream<List<NoticeModel>> watchAllNotices() {
    return _notices.orderBy('createdAt', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((doc) => NoticeModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> createNotice(NoticeModel notice) async {
    await _notices.add(notice.toMap());

    final audienceRole = notice.audience == NoticeAudiences.allTeachers
        ? AppRoles.teacher
        : (notice.audience == NoticeAudiences.allStudents ||
                notice.audience == NoticeAudiences.batch)
            ? AppRoles.student
            : 'all';

    await _notificationService.send(
      title: 'Notice: ${notice.title}',
      body: notice.body,
      type: 'notice',
      audienceRole: audienceRole,
      semesterId: notice.semesterId,
      courseId: notice.courseId,
    );
    await _activityService.log(
      message: 'Published notice "${notice.title}"',
      actorId: notice.createdBy,
      type: 'notice',
    );
  }

  Future<void> updateNotice(NoticeModel notice) async {
    await _notices.doc(notice.id).update(notice.toMap());
  }

  Future<void> deleteNotice(String noticeId) async {
    await _notices.doc(noticeId).delete();
  }

  /// Client-side audience filter matching the notice targeting spec.
  /// [studentSemesterId] is resolved from batches/{user.batch}.
  static List<NoticeModel> filterForUser({
    required List<NoticeModel> all,
    required UserModel user,
    required Set<String> courseIds,
    String? studentSemesterId,
  }) {
    if (user.isAdmin) return all;
    return all.where((n) {
      switch (n.audience) {
        case NoticeAudiences.allStudents:
          return user.isStudent;
        case NoticeAudiences.allTeachers:
          return user.isTeacher;
        case NoticeAudiences.batch:
          if (user.isTeacher) return true;
          return user.batch != null &&
              n.batch != null &&
              user.batch!.trim() == n.batch!.trim();
        case NoticeAudiences.semester:
          if (user.isTeacher) return true;
          return studentSemesterId != null &&
              studentSemesterId.isNotEmpty &&
              studentSemesterId == n.semesterId;
        case NoticeAudiences.course:
          return n.courseId != null && courseIds.contains(n.courseId);
        case NoticeAudiences.department:
          return n.department != null &&
              user.department.toLowerCase() == n.department!.toLowerCase();
        default:
          return false;
      }
    }).toList();
  }
}
