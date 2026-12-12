import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/result_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/result_service.dart';
import '../../services/semester_service.dart';
import '../../services/user_service.dart';
import 'course_detail_screen.dart';

class StudentCoursesTab extends StatefulWidget {
  const StudentCoursesTab({super.key});

  @override
  State<StudentCoursesTab> createState() => _StudentCoursesTabState();
}

class _StudentCoursesTabState extends State<StudentCoursesTab> {
  final _enrollmentService = EnrollmentService();
  final _courseService = CourseService();
  final _semesterService = SemesterService();
  final _resultService = ResultService();
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final userService = context.read<UserService>();
    final theme = Theme.of(context);

    return StreamBuilder<List<EnrollmentModel>>(
      key: ValueKey(_retrySeed),
      stream: _enrollmentService.watchEnrollmentsForStudent(user.uid),
      builder: (context, enrollSnap) {
        if (enrollSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading courses...');
        }
        if (enrollSnap.hasError) {
          return ErrorState(
            message: 'Could not load your enrollments.',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final enrolledIds = (enrollSnap.data ?? const <EnrollmentModel>[])
            .map((e) => e.courseId)
            .toSet();
        if (enrolledIds.isEmpty) {
          return const EmptyState(
            icon: Icons.book_outlined,
            message: 'You are not enrolled in any courses yet.',
          );
        }

        return StreamBuilder<List<CourseModel>>(
          stream: _courseService.watchAllCourses(),
          builder: (context, courseSnap) {
            if (courseSnap.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }
            if (courseSnap.hasError) {
              return ErrorState(
                message: 'Could not load courses.',
                retry: () => setState(() => _retrySeed++),
              );
            }

            final courses = (courseSnap.data ?? const <CourseModel>[])
                .where((c) => enrolledIds.contains(c.id))
                .toList();

            if (courses.isEmpty) {
              return const EmptyState(
                icon: Icons.book_outlined,
                message: 'No enrolled courses found.',
              );
            }

            return StreamBuilder<List<UserModel>>(
              stream: userService.watchUsersByRole(AppRoles.teacher),
              builder: (context, teacherSnap) {
                final teachersById = {
                  for (final t in teacherSnap.data ?? const <UserModel>[])
                    t.uid: t,
                };

                return StreamBuilder<List<SemesterModel>>(
                  stream: _semesterService.watchAllSemesters(),
                  builder: (context, semSnap) {
                    final semestersById = {
                      for (final s in semSnap.data ?? const <SemesterModel>[])
                        s.id: s,
                    };

                    return StreamBuilder<List<ResultModel>>(
                      stream: _resultService
                          .watchStudentPublishedResults(user.uid),
                      builder: (context, resultSnap) {
                        final resultsByCourse = {
                          for (final r
                              in resultSnap.data ?? const <ResultModel>[])
                            r.courseId: r,
                        };

                        return ListView.separated(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          itemCount: courses.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final course = courses[index];
                            final teacher = teachersById[course.teacherId];
                            final semester = semestersById[course.semesterId];
                            final result = resultsByCourse[course.id];

                            return AppCard(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => CourseDetailScreen(
                                    courseId: course.id,
                                    teacherName:
                                        teacher?.name ?? 'TBA',
                                    semesterName: semester?.name ?? '',
                                    publishedResult: result,
                                  ),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${course.code} — ${course.name}',
                                          style: theme.textTheme.titleMedium,
                                        ),
                                        const SizedBox(height: AppSpacing.xs),
                                        Text(
                                          '${course.formattedCredit} credits • '
                                          '${teacher?.name ?? 'Teacher TBA'}'
                                          '${semester != null ? ' • ${semester.name}' : ''}',
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (result != null) ...[
                                    StatusBadge(
                                      status: ResultStatus.published,
                                      label: result.grade,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                  ],
                                  const Icon(Icons.chevron_right),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}
