import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/activity_model.dart';

class ActivityService {
  ActivityService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _activities =>
      _firestore.collection(AppCollections.activities);

  Future<void> log({
    required String message,
    required String actorId,
    required String type,
  }) async {
    try {
      final activity = ActivityModel(
        id: '',
        message: message,
        actorId: actorId,
        type: type,
        createdAt: DateTime.now(),
      );
      await _activities.add(activity.toMap());
    } catch (_) {
      // Activity logging is best-effort and should not block primary writes.
    }
  }

  Stream<List<ActivityModel>> watchRecent({int limit = 25}) {
    return _activities
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ActivityModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }
}
