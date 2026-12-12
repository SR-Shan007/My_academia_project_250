import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/assignment_model.dart';
import '../../models/batch_model.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/exam_model.dart';
import '../../models/notice_model.dart';
import '../../models/routine_model.dart';
import '../../models/submission_model.dart';
import '../../models/user_model.dart';
import '../../services/assignment_service.dart';
import '../../services/batch_service.dart';
import '../../services/course_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/exam_service.dart';
import '../../services/notice_service.dart';
import '../../services/routine_service.dart';
import 'assignments_screen.dart';
import 'results_screen.dart';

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
  final _assignmentService = AssignmentService();
  final _noticeService = NoticeService();
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();

    return StreamBuilder<BatchModel?>(
      stream: _batchService.watchBatch(user.batch),
      builder: (context, batchSnap) {
        final studentSemesterId = batchSnap.data?.semesterId;

        return StreamBuilder<List<EnrollmentModel>>(
          key: ValueKey(_retrySeed),
          stream: _enrollmentService.watchEnrollmentsForStudent(user.uid),
          builder: (context, enrollSnap) {
            if (enrollSnap.connectionState == ConnectionState.waiting) {
              return const LoadingView(message: 'Loading dashboard...');
            }
            if (enrollSnap.hasError) {
              return ErrorState(
                message: 'Could not load your dashboard.',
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

                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            label: 'Assignments',
                            value: 'View',
                            icon: Icons.assignment_outlined,
                            color: AppColors.assignmentEvent,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => StudentAssignmentsScreen(
                                  enrolledCourseIds: enrolledCourseIds,
                                  coursesById: coursesById,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: StatCard(
                            label: 'Results & GPA',
                            value: 'View',
                            icon: Icons.grade_outlined,
                            color: AppColors.seed,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const StudentResultsScreen(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SectionHeader(title: 'Upcoming Classes'),
                    _buildUpcomingClasses(
                      user,
                      studentSemesterId,
                      enrolledCourseIds,
                      coursesById,
                    ),
                    const SectionHeader(title: 'Upcoming Exams'),
                    _buildUpcomingExams(enrolledCourseIds, coursesById),
                    const SectionHeader(title: 'Active Assignments'),
                    _buildActiveAssignments(
                      user,
                      enrolledCourseIds,
                      coursesById,
                    ),
                    const SectionHeader(title: 'Recent Notices'),
                    _buildRecentNotices(
                      user,
                      enrolledCourseIds,
                      studentSemesterId,
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildUpcomingClasses(
    UserModel user,
    String? studentSemesterId,
    Set<String> courseIds,
    Map<String, CourseModel> coursesById,
  ) {
    return StreamBuilder<List<RoutineModel>>(
      stream: _routineService.watchPublishedRoutines(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        final now = DateTime.now();
        final relevant = (snap.data ?? const <RoutineModel>[]).where((r) {
          if (courseIds.contains(r.courseId)) return true;
          if (user.batch != null &&
              r.batch.isNotEmpty &&
              r.batch == user.batch) {
            return true;
          }
          return studentSemesterId != null &&
              studentSemesterId.isNotEmpty &&
              r.semesterId == studentSemesterId;
        }).toList();

        final occurrences = <(RoutineModel, DateTime)>[];
        for (final r in relevant) {
          final next = r.nextOccurrence(now);
          if (next != null) occurrences.add((r, next));
        }
        occurrences.sort((a, b) => a.$2.compareTo(b.$2));
        final top = occurrences.take(5).toList();

        if (top.isEmpty) {
          return const AppCard(
            child: Text('No published upcoming classes yet.'),
          );
        }

        return Column(
          children: top.map((item) {
            final routine = item.$1;
            final nextDt = item.$2;
            final course = coursesById[routine.courseId];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: EventTile(
                type: EventTypes.classSession,
                title: course != null
                    ? '${course.code} — ${course.name}'
                    : 'Scheduled Class',
                courseName:
                    'Room ${routine.room} • ${routine.startTime}-${routine.endTime}',
                dateTime: nextDt,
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
          return const LoadingView();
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
          return const AppCard(child: Text('No upcoming published exams.'));
        }

        return Column(
          children: upcoming.map((exam) {
            final course = coursesById[exam.courseId];
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: EventTile(
                type: EventTypes.exam,
                title:
                    '${course?.code ?? 'Course'} ${ExamTypes.label(exam.examType)}',
                courseName:
                    'Room ${exam.room} • ${exam.startTime}-${exam.endTime}',
                dateTime: exam.startDateTime,
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildActiveAssignments(
    UserModel user,
    Set<String> courseIds,
    Map<String, CourseModel> coursesById,
  ) {
    if (courseIds.isEmpty) {
      return const AppCard(child: Text('No enrolled courses yet.'));
    }

    return StreamBuilder<List<AssignmentModel>>(
      stream: _assignmentService.watchAssignmentsForCourses(courseIds.toList()),
      builder: (context, assignSnap) {
        if (assignSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }
        final active = (assignSnap.data ?? const <AssignmentModel>[])
            .where((a) => !a.isPastDeadline)
            .take(5)
            .toList();

        if (active.isEmpty) {
          return const AppCard(child: Text('No active assignments right now.'));
        }

        return StreamBuilder<List<SubmissionModel>>(
          stream: _assignmentService.watchStudentSubmissions(user.uid),
          builder: (context, subSnap) {
            final submittedIds = (subSnap.data ?? const <SubmissionModel>[])
                .map((s) => s.assignmentId)
                .toSet();

            return Column(
              children: active.map((a) {
                final submitted = submittedIds.contains(a.id);
                final course = coursesById[a.courseId];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: EventTile(
                    type: EventTypes.assignment,
                    title: a.title,
                    courseName: course?.code ?? 'Course',
                    dateTime: a.deadline,
                    trailing: StatusBadge(
                      status: submitted
                          ? AttendanceStatus.present
                          : AttendanceStatus.absent,
                      label: submitted ? 'Submitted' : 'Pending',
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => StudentAssignmentDetailScreen(
                          assignment: a,
                          courseName: course?.name ?? 'Course',
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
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
          return const AppCard(child: Text('No recent notices.'));
        }

        return Column(
          children: visible.map((n) {
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            n.title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        CategoryChip(
                          label: NoticeCategories.label(n.category),
                          color: AppColors.noticeCategoryColor(n.category),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      AppUtils.formatDate(n.createdAt),
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
