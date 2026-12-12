import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/batch_model.dart';
import 'activity_service.dart';

class BatchService {
  BatchService({
    FirebaseFirestore? firestore,
    ActivityService? activityService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _activityService = activityService ?? ActivityService();

  final FirebaseFirestore _firestore;
  final ActivityService _activityService;

  CollectionReference<Map<String, dynamic>> get _batches =>
      _firestore.collection(AppCollections.batches);

  Stream<List<BatchModel>> watchAllBatches() {
    return _batches.orderBy('batch', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((doc) => BatchModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<BatchModel?> watchBatch(String? batchCode) {
    if (batchCode == null || batchCode.trim().isEmpty) {
      return Stream.value(null);
    }
    return _batches.doc(batchCode.trim()).snapshots().map((snap) {
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return BatchModel.fromMap(snap.id, data);
    });
  }

  Future<void> saveBatch({
    required String batch,
    required String semesterId,
    required String actorId,
    String? semesterName,
  }) async {
    final code = batch.trim();
    final model = BatchModel(batch: code, semesterId: semesterId.trim());
    await _batches.doc(code).set(model.toMap());
    await _activityService.log(
      message:
          'Set batch $code semester to ${semesterName ?? semesterId}',
      actorId: actorId,
      type: 'batch',
    );
  }

  Future<void> deleteBatch(String batch, String actorId) async {
    await _batches.doc(batch.trim()).delete();
    await _activityService.log(
      message: 'Deleted batch $batch',
      actorId: actorId,
      type: 'batch',
    );
  }
}
