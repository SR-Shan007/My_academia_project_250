import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import 'course_detail_screen.dart';

class StudentCoursesTab extends StatefulWidget {
  const StudentCoursesTab({super.key});

  @override
  State<StudentCoursesTab> createState() => _StudentCoursesTabState();
}

class _StudentCoursesTabState extends State<StudentCoursesTab> {
  final _courseService = CourseService();
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return StreamBuilder<List<EnrollmentModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchEnrollmentsForStudent(user.uid),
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

        final enrollments = enrollSnap.data ?? const <EnrollmentModel>[];
        final enrollmentsByCourseId = {
          for (final e in enrollments) e.courseId: e,
        };
        if (enrollmentsByCourseId.isEmpty) {
          return const EmptyState(
            icon: Icons.book_outlined,
            message: 'No courses enrolled yet.',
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

            final enrolledCourses = (courseSnap.data ?? const <CourseModel>[])
                .where((c) => enrollmentsByCourseId.containsKey(c.id))
                .toList();

            if (enrolledCourses.isEmpty) {
              return const EmptyState(
                icon: Icons.book_outlined,
                message: 'No enrolled courses found.',
              );
            }

            final totalCredits = enrolledCourses.fold<double>(
              0,
              (sum, c) => sum + c.credit,
            );
            final formattedCredits =
                totalCredits == totalCredits.truncateToDouble()
                    ? totalCredits.toInt().toString()
                    : totalCredits.toStringAsFixed(1);

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                AppCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Enrolled Courses',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            '${enrolledCourses.length}',
                            style: theme.textTheme.titleLarge,
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Total Credits',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            formattedCredits,
                            style: theme.textTheme.titleLarge,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ...enrolledCourses.map((course) {
                  final enrollment = enrollmentsByCourseId[course.id];
                  final grade = enrollment?.grade;
                  final remarks = enrollment?.remarks;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: AppCard(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => CourseDetailScreen(
                              courseId: course.id,
                              enrollment: enrollment,
                            ),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  course.name,
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  '${course.code} • ${course.formattedCredit} credits',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (remarks != null && remarks.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    remarks,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: grade != null
                                  ? theme.colorScheme.primaryContainer
                                  : theme.colorScheme.surfaceContainerHighest,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.chip),
                            ),
                            child: Text(
                              grade != null ? 'Grade: $grade' : 'Pending',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: grade != null
                                    ? theme.colorScheme.onPrimaryContainer
                                    : theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        );
      },
    );
  }
}
