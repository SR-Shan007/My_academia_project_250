import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class ConfigService {
  ConfigService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> get _appConfig =>
      _firestore.collection(AppCollections.config).doc(AppCollections.configAppDoc);

  Stream<String> watchResultPortalUrl() {
    return _appConfig.snapshots().map((snapshot) {
      final data = snapshot.data();
      return (data?['resultPortalUrl'] as String? ?? '').trim();
    });
  }

  Future<void> updateResultPortalUrl(String url) async {
    await _appConfig.set(
      {'resultPortalUrl': url.trim()},
      SetOptions(merge: true),
    );
  }
}
