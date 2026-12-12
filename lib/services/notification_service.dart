import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/notification_model.dart';
import '../models/user_model.dart';

class NotificationService {
  NotificationService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _notifications =>
      _firestore.collection(AppCollections.notifications);

  Future<void> send({
    required String title,
    required String body,
    required String type,
    required String audienceRole,
    String? semesterId,
    String? courseId,
    String? userId,
  }) async {
    try {
      final item = NotificationModel(
        id: '',
        title: title,
        body: body,
        type: type,
        audienceRole: audienceRole,
        semesterId: semesterId,
        courseId: courseId,
        userId: userId,
        createdAt: DateTime.now(),
      );
      await _notifications.add(item.toMap());
    } catch (_) {
      // Notification creation is best-effort so primary actions still succeed.
    }
  }

  Stream<List<NotificationModel>> watchRecent({int limit = 100}) {
    return _notifications
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => NotificationModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  /// Filters notifications relevant to [user] given their enrolled/assigned [courseIds]
  /// and optional [studentSemesterId] resolved from batches/{user.batch}.
  static List<NotificationModel> filterForUser({
    required List<NotificationModel> all,
    required UserModel user,
    required Set<String> courseIds,
    String? studentSemesterId,
  }) {
    return all.where((n) {
      if (n.userId != null && n.userId!.isNotEmpty) {
        return n.userId == user.uid;
      }
      if (n.audienceRole != 'all' && n.audienceRole != user.role) {
        return false;
      }
      if (n.semesterId != null && n.semesterId!.isNotEmpty) {
        if (user.isStudent &&
            studentSemesterId != null &&
            studentSemesterId != n.semesterId) {
          return false;
        }
      }
      if (n.courseId != null && n.courseId!.isNotEmpty) {
        if (!user.isAdmin && !courseIds.contains(n.courseId)) return false;
      }
      return true;
    }).toList();
  }

  static int unreadCount({
    required List<NotificationModel> visible,
    required DateTime? lastReadAt,
  }) {
    if (lastReadAt == null) return visible.length;
    return visible.where((n) => n.createdAt.isAfter(lastReadAt)).length;
  }
}
