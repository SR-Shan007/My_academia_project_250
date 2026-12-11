import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/notice_model.dart';

class NoticeService {
  NoticeService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _notices =>
      _firestore.collection(AppCollections.notices);

  Stream<List<NoticeModel>> watchAllNotices() {
    return _notices
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => NoticeModel.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> createNotice(NoticeModel notice) async {
    await _notices.add(notice.toMap());
  }

  Future<void> deleteNotice(String noticeId) async {
    await _notices.doc(noticeId).delete();
  }
}
