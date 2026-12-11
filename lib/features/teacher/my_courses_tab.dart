import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import 'course_manage_screen.dart';

class TeacherMyCoursesTab extends StatefulWidget {
  const TeacherMyCoursesTab({super.key});

  @override
  State<TeacherMyCoursesTab> createState() => _TeacherMyCoursesTabState();
}

class _TeacherMyCoursesTabState extends State<TeacherMyCoursesTab> {
  final _courseService = CourseService();
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return StreamBuilder<List<CourseModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchTeacherCourses(user.uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading your courses...');
        }
        if (snapshot.hasError) {
          return ErrorState(
            message: 'Could not load your courses.',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final courses = snapshot.data ?? const <CourseModel>[];
        if (courses.isEmpty) {
          return const EmptyState(
            icon: Icons.class_outlined,
            message: 'No courses assigned to you yet.',
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(AppSpacing.lg),
          itemCount: courses.length,
          separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
          itemBuilder: (context, index) {
            final course = courses[index];
            return AppCard(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CourseManageScreen(course: course),
                  ),
                );
              },
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(course.name, style: theme.textTheme.titleMedium),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${course.code} • ${course.formattedCredit} credits • '
                          '${course.materials.length} materials',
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
  }
}
