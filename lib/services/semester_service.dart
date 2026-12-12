import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/semester_model.dart';
import 'activity_service.dart';

class SemesterService {
  SemesterService({
    FirebaseFirestore? firestore,
    ActivityService? activityService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _activityService = activityService ?? ActivityService();

  final FirebaseFirestore _firestore;
  final ActivityService _activityService;

  CollectionReference<Map<String, dynamic>> get _semesters =>
      _firestore.collection(AppCollections.semesters);

  Stream<List<SemesterModel>> watchAllSemesters() {
    return _semesters.orderBy('startDate', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((doc) => SemesterModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> createSemester(SemesterModel semester, String actorId) async {
    await _semesters.add(semester.toMap());
    await _activityService.log(
      message: 'Created semester ${semester.name}',
      actorId: actorId,
      type: 'semester',
    );
  }

  Future<void> updateSemester(SemesterModel semester) async {
    await _semesters.doc(semester.id).update(semester.toMap());
  }

  Future<void> setActiveSemester(String semesterId, String actorId) async {
    final snapshot = await _semesters.get();
    final batch = _firestore.batch();
    String activeName = semesterId;
    for (final doc in snapshot.docs) {
      final isTarget = doc.id == semesterId;
      if (isTarget) activeName = (doc.data()['name'] as String?) ?? semesterId;
      batch.update(doc.reference, {'isActive': isTarget});
    }
    await batch.commit();
    await _activityService.log(
      message: 'Set active semester to $activeName',
      actorId: actorId,
      type: 'semester',
    );
  }

  Future<void> deleteSemester(String semesterId) async {
    await _semesters.doc(semesterId).delete();
  }
}
