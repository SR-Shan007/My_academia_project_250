import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';
import '../models/attendance_model.dart';

class AttendanceService {
  AttendanceService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _attendance =>
      _firestore.collection(AppCollections.attendance);

  Future<AttendanceModel?> getAttendance({
    required String courseId,
    required String dateKey,
  }) async {
    final id = AttendanceModel.docId(courseId, dateKey);
    final snapshot = await _attendance.doc(id).get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return AttendanceModel.fromMap(snapshot.id, data);
  }

  Future<void> saveAttendance(AttendanceModel attendance) async {
    final id = AttendanceModel.docId(attendance.courseId, attendance.date);
    await _attendance.doc(id).set(attendance.toMap());
  }

  /// Live list of attendance records for a course, sorted newest date first.
  Stream<List<AttendanceModel>> watchCourseAttendance(String courseId) {
    return _attendance
        .where('courseId', isEqualTo: courseId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map((doc) => AttendanceModel.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => b.date.compareTo(a.date));
      return list;
    });
  }
}
