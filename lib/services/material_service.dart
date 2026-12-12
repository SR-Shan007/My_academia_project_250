import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/material_model.dart';
import 'notification_service.dart';

class MaterialService {
  MaterialService({
    FirebaseFirestore? firestore,
    NotificationService? notificationService,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _notificationService = notificationService ?? NotificationService();

  final FirebaseFirestore _firestore;
  final NotificationService _notificationService;

  CollectionReference<Map<String, dynamic>> get _materials =>
      _firestore.collection(AppCollections.materials);

  Stream<List<MaterialModel>> watchAllMaterials() {
    return _materials.orderBy('createdAt', descending: true).snapshots().map(
          (snap) => snap.docs
              .map((doc) => MaterialModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Stream<List<MaterialModel>> watchCourseMaterials(String courseId) {
    return _materials
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((doc) => MaterialModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> addMaterial(
    MaterialModel material, {
    required String courseCode,
  }) async {
    await _materials.add(material.toMap());
    await _notificationService.send(
      title: 'New Material: $courseCode',
      body: '${material.title} (${MaterialTypes.label(material.type)}) added.',
      type: 'material',
      audienceRole: AppRoles.student,
      courseId: material.courseId,
    );
  }

  Future<void> updateMaterial(MaterialModel material) async {
    await _materials.doc(material.id).update(material.toMap());
  }

  Future<void> deleteMaterial(String materialId) async {
    await _materials.doc(materialId).delete();
  }
}
