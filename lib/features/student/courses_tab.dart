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

        final enrolledIds =
            (enrollSnap.data ?? const <EnrollmentModel>[]).map((e) => e.courseId).toSet();
        if (enrolledIds.isEmpty) {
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
                .where((c) => enrolledIds.contains(c.id))
                .toList();

            if (enrolledCourses.isEmpty) {
              return const EmptyState(
                icon: Icons.book_outlined,
                message: 'No enrolled courses found.',
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: enrolledCourses.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, index) {
                final course = enrolledCourses[index];
                return AppCard(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CourseDetailScreen(courseId: course.id),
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
                          ],
                        ),
                      ),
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
  }
}
