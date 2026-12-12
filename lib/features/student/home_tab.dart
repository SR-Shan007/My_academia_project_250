import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/batch_model.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/exam_model.dart';
import '../../models/notice_model.dart';
import '../../models/routine_model.dart';
import '../../models/user_model.dart';
import '../../services/batch_service.dart';
import '../../services/course_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/exam_service.dart';
import '../../services/notice_service.dart';
import '../../services/routine_service.dart';

class StudentHomeTab extends StatefulWidget {
  const StudentHomeTab({super.key});

  @override
  State<StudentHomeTab> createState() => _StudentHomeTabState();
}

class _StudentHomeTabState extends State<StudentHomeTab> {
  final _enrollmentService = EnrollmentService();
  final _courseService = CourseService();
  final _batchService = BatchService();
  final _routineService = RoutineService();
  final _examService = ExamService();
  final _noticeService = NoticeService();
  int _retrySeed = 0;

  String _greeting(String fullName) {
    final hour = DateTime.now().hour;
    final prefix = hour < 12
        ? 'Good morning'
        : (hour < 17 ? 'Good afternoon' : 'Good evening');
    final first = fullName.trim().split(RegExp(r'\s+')).first;
    return first.isEmpty ? prefix : '$prefix, $first';
  }

  Future<void> _refresh() async {
    setState(() => _retrySeed++);
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return StreamBuilder<BatchModel?>(
      stream: _batchService.watchBatch(user.batch),
      builder: (context, batchSnap) {
        final studentSemesterId = batchSnap.data?.semesterId;

        return StreamBuilder<List<EnrollmentModel>>(
          key: ValueKey(_retrySeed),
          stream: _enrollmentService.watchEnrollmentsForStudent(user.uid),
          builder: (context, enrollSnap) {
            if (enrollSnap.connectionState == ConnectionState.waiting) {
              return const LoadingView.list();
            }
            if (enrollSnap.hasError) {
              return ErrorState(
                message: 'Could not load your dashboard. Please try again.',
                error: enrollSnap.error,
                retry: () => setState(() => _retrySeed++),
              );
            }

            final enrolledCourseIds =
                (enrollSnap.data ?? const <EnrollmentModel>[])
                    .map((e) => e.courseId)
                    .toSet();

            return StreamBuilder<List<CourseModel>>(
              stream: _courseService.watchAllCourses(),
              builder: (context, courseSnap) {
                final coursesById = {
                  for (final c in courseSnap.data ?? const <CourseModel>[])
                    c.id: c,
                };

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      Text(
                        _greeting(user.name),
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        AppUtils.formatDate(DateTime.now()),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SectionHeader(title: "Today's Classes"),
                      _buildTodaysClasses(
                        user,
                        studentSemesterId,
                        enrolledCourseIds,
                        coursesById,
                      ),
                      const SectionHeader(title: 'Upcoming Exams'),
                      _buildUpcomingExams(enrolledCourseIds, coursesById),
                      const SectionHeader(title: 'Recent Notices'),
                      _buildRecentNotices(
                        user,
                        enrolledCourseIds,
                        studentSemesterId,
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  bool _occursToday(RoutineModel r, DateTime today) {
    if (r.date != null) {
      return r.date!.year == today.year &&
          r.date!.month == today.month &&
          r.date!.day == today.day;
    }
    return r.dayOfWeek == today.weekday;
  }

  DateTime _combineDateAndStart(DateTime day, String startTime) {
    final parts = startTime.split(':');
    final hour = parts.length == 2 ? (int.tryParse(parts[0]) ?? 9) : 9;
    final minute = parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  Widget _buildTodaysClasses(
    UserModel user,
    String? studentSemesterId,
    Set<String> courseIds,
    Map<String, CourseModel> coursesById,
  ) {
    return StreamBuilder<List<RoutineModel>>(
      stream: _routineService.watchPublishedRoutines(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView.list(itemCount: 2);
        }
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final relevant = (snap.data ?? const <RoutineModel>[]).where((r) {
          if (!_occursToday(r, today)) return false;
          if (courseIds.contains(r.courseId)) return true;
          if (user.batch != null &&
              r.batch.isNotEmpty &&
              r.batch == user.batch) {
            return true;
          }
          return studentSemesterId != null &&
              studentSemesterId.isNotEmpty &&
              r.semesterId == studentSemesterId;
        }).toList()
          ..sort((a, b) => a.startTime.compareTo(b.startTime));

        if (relevant.isEmpty) {
          return const AppCard(
            child: EmptyState(
              icon: Icons.school_outlined,
              message: 'No classes today. Enjoy your day!',
            ),
          );
        }

        return Column(
          children: relevant.map((routine) {
            final course = coursesById[routine.courseId];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: EventTile(
                type: EventTypes.classSession,
                title: course != null
                    ? '${course.code} — ${course.name}'
                    : 'Scheduled Class',
                courseName: 'Room ${routine.room}',
                dateTime: _combineDateAndStart(today, routine.startTime),
                timeChip: '${routine.startTime} - ${routine.endTime}',
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildUpcomingExams(
    Set<String> courseIds,
    Map<String, CourseModel> coursesById,
  ) {
    return StreamBuilder<List<ExamModel>>(
      stream: _examService.watchPublishedExams(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView.list(itemCount: 2);
        }
        final now = DateTime.now();
        final startOfToday = DateTime(now.year, now.month, now.day);
        final upcoming = (snap.data ?? const <ExamModel>[])
            .where(
              (e) =>
                  courseIds.contains(e.courseId) &&
                  !e.startDateTime.isBefore(startOfToday),
            )
            .take(5)
            .toList();

        if (upcoming.isEmpty) {
          return const AppCard(
            child: EmptyState(
              icon: Icons.quiz_outlined,
              message: 'No upcoming published exams.',
            ),
          );
        }

        return Column(
          children: upcoming.map((exam) {
            final course = coursesById[exam.courseId];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: EventTile(
                type: EventTypes.exam,
                title:
                    '${course?.code ?? 'Course'} ${ExamTypes.label(exam.examType)}',
                courseName: 'Room ${exam.room}',
                dateTime: exam.startDateTime,
                timeChip: '${exam.startTime} - ${exam.endTime}',
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildRecentNotices(
    UserModel user,
    Set<String> courseIds,
    String? studentSemesterId,
  ) {
    return StreamBuilder<List<NoticeModel>>(
      stream: _noticeService.watchAllNotices(),
      builder: (context, snap) {
        final visible = NoticeService.filterForUser(
          all: snap.data ?? const <NoticeModel>[],
          user: user,
          courseIds: courseIds,
          studentSemesterId: studentSemesterId,
        ).take(5).toList();

        if (visible.isEmpty) {
          return const AppCard(
            child: EmptyState(
              icon: Icons.campaign_outlined,
              message: 'No recent notices.',
            ),
          );
        }

        return Column(
          children: visible.map((n) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: EventTile(
                type: EventTypes.notice,
                title: n.title,
                courseName: NoticeCategories.label(n.category),
                dateTime: n.createdAt,
                note: n.body,
                trailing: CategoryChip(
                  label: NoticeCategories.label(n.category),
                  color: AppColors.noticeCategoryColor(n.category),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
