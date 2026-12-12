import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/exam_model.dart';
import '../../models/routine_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/exam_service.dart';
import '../../services/routine_service.dart';
import 'notices_screen.dart';

class TeacherHomeTab extends StatefulWidget {
  const TeacherHomeTab({super.key});

  @override
  State<TeacherHomeTab> createState() => _TeacherHomeTabState();
}

class _TeacherHomeTabState extends State<TeacherHomeTab> {
  final _courseService = CourseService();
  final _routineService = RoutineService();
  final _examService = ExamService();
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

    return StreamBuilder<List<CourseModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchTeacherCourses(user.uid),
      builder: (context, courseSnap) {
        if (courseSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView.list();
        }
        if (courseSnap.hasError) {
          return ErrorState(
            message: 'Could not load your assigned courses. Please try again.',
            error: courseSnap.error,
            retry: () => setState(() => _retrySeed++),
          );
        }

        final courses = courseSnap.data ?? const <CourseModel>[];
        final coursesById = {for (final c in courses) c.id: c};
        final courseIds = courses.map((c) => c.id).toSet();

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
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      label: 'My Courses',
                      value: '${courses.length}',
                      icon: Icons.class_outlined,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: StatCard(
                      label: 'Notices',
                      value: 'View',
                      icon: Icons.campaign_outlined,
                      color: AppColors.noticeEvent,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              TeacherNoticesScreen(courseIds: courseIds),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SectionHeader(title: "Today's Classes"),
              _buildClasses(user.uid, coursesById, todayOnly: true),
              const SectionHeader(title: 'Upcoming Classes (Next 7 Days)'),
              _buildClasses(user.uid, coursesById, todayOnly: false),
              const SectionHeader(title: 'Upcoming Exams'),
              _buildUpcomingExams(courseIds, coursesById),
            ],
          ),
        );
      },
    );
  }

  DateTime _combineDateAndStart(DateTime day, String startTime) {
    final parts = startTime.split(':');
    final hour = parts.length == 2 ? (int.tryParse(parts[0]) ?? 9) : 9;
    final minute = parts.length == 2 ? (int.tryParse(parts[1]) ?? 0) : 0;
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  bool _occursOnDay(RoutineModel r, DateTime day) {
    if (r.date != null) {
      return r.date!.year == day.year &&
          r.date!.month == day.month &&
          r.date!.day == day.day;
    }
    return r.dayOfWeek == day.weekday;
  }

  Widget _buildClasses(
    String teacherUid,
    Map<String, CourseModel> coursesById, {
    required bool todayOnly,
  }) {
    return StreamBuilder<List<RoutineModel>>(
      stream: _routineService.watchPublishedRoutines(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView.list(itemCount: 2);
        }
        if (snap.hasError) {
          return ErrorState(
            message: 'Could not load your classes. Please try again.',
            error: snap.error,
            retry: () => setState(() => _retrySeed++),
          );
        }

        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final routines = (snap.data ?? const <RoutineModel>[])
            .where(
              (r) =>
                  coursesById.containsKey(r.courseId) ||
                  r.teacherId == teacherUid,
            )
            .toList();

        final occurrences = <(RoutineModel, DateTime)>[];
        if (todayOnly) {
          for (final r in routines) {
            if (_occursOnDay(r, todayStart)) {
              occurrences.add((r, _combineDateAndStart(todayStart, r.startTime)));
            }
          }
        } else {
          for (var offset = 1; offset <= 7; offset++) {
            final day = todayStart.add(Duration(days: offset));
            for (final r in routines) {
              if (_occursOnDay(r, day)) {
                occurrences.add((r, _combineDateAndStart(day, r.startTime)));
              }
            }
          }
        }
        occurrences.sort((a, b) => a.$2.compareTo(b.$2));

        if (occurrences.isEmpty) {
          return AppCard(
            child: EmptyState(
              icon: Icons.school_outlined,
              message: todayOnly
                  ? 'No classes today. Enjoy your day!'
                  : 'No published classes in the next 7 days.',
            ),
          );
        }

        return Column(
          children: occurrences.map((entry) {
            final r = entry.$1;
            final dt = entry.$2;
            final course = coursesById[r.courseId];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: EventTile(
                type: EventTypes.classSession,
                title: course != null
                    ? '${course.code} — ${course.name}'
                    : 'Class',
                courseName: 'Room ${r.room}',
                dateTime: dt,
                timeChip: '${r.startTime} - ${r.endTime}',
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
    if (courseIds.isEmpty) {
      return const AppCard(
        child: EmptyState(
          icon: Icons.quiz_outlined,
          message: 'No courses assigned yet.',
        ),
      );
    }
    return StreamBuilder<List<ExamModel>>(
      stream: _examService.watchPublishedExams(),
      builder: (context, snap) {
        final now = DateTime.now();
        final startOfToday = DateTime(now.year, now.month, now.day);
        final exams = (snap.data ?? const <ExamModel>[])
            .where(
              (e) =>
                  courseIds.contains(e.courseId) &&
                  !e.startDateTime.isBefore(startOfToday),
            )
            .take(5)
            .toList();

        if (exams.isEmpty) {
          return const AppCard(
            child: EmptyState(
              icon: Icons.quiz_outlined,
              message: 'No upcoming exams.',
            ),
          );
        }

        return Column(
          children: exams.map((e) {
            final course = coursesById[e.courseId];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: EventTile(
                type: EventTypes.exam,
                title:
                    '${course?.code ?? 'Course'} ${ExamTypes.label(e.examType)}',
                courseName: 'Room ${e.room}',
                dateTime: e.startDateTime,
                timeChip: '${e.startTime} - ${e.endTime}',
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
