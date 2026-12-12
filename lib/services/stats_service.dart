import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/constants.dart';

class DashboardStats {
  const DashboardStats({
    required this.totalStudents,
    required this.totalTeachers,
    required this.totalCourses,
    required this.activeSemesters,
    required this.totalEnrollments,
    required this.upcomingExams,
  });

  final int totalStudents;
  final int totalTeachers;
  final int totalCourses;
  final int activeSemesters;
  final int totalEnrollments;
  final int upcomingExams;
}

class StatsService {
  StatsService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Uses Firestore count() aggregate queries for dashboard stat cards.
  Future<DashboardStats> fetchDashboardStats() async {
    final now = Timestamp.fromDate(DateTime.now());

    final results = await Future.wait<AggregateQuerySnapshot>([
      _firestore
          .collection(AppCollections.users)
          .where('role', isEqualTo: AppRoles.student)
          .count()
          .get(),
      _firestore
          .collection(AppCollections.users)
          .where('role', isEqualTo: AppRoles.teacher)
          .count()
          .get(),
      _firestore.collection(AppCollections.courses).count().get(),
      _firestore
          .collection(AppCollections.semesters)
          .where('isActive', isEqualTo: true)
          .count()
          .get(),
      _firestore.collection(AppCollections.enrollments).count().get(),
      _firestore
          .collection(AppCollections.exams)
          .where('date', isGreaterThanOrEqualTo: now)
          .count()
          .get(),
    ]);

    return DashboardStats(
      totalStudents: results[0].count ?? 0,
      totalTeachers: results[1].count ?? 0,
      totalCourses: results[2].count ?? 0,
      activeSemesters: results[3].count ?? 0,
      totalEnrollments: results[4].count ?? 0,
      upcomingExams: results[5].count ?? 0,
    );
  }
}
