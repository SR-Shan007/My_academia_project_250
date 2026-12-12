import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';

class StudentMaterialsTab extends StatefulWidget {
  const StudentMaterialsTab({super.key});

  @override
  State<StudentMaterialsTab> createState() => _StudentMaterialsTabState();
}

class _StudentMaterialsTabState extends State<StudentMaterialsTab> {
  final _courseService = CourseService();
  String _selectedType = 'all';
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
          return const LoadingView(message: 'Loading course materials...');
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
            icon: Icons.folder_open_outlined,
            message: 'Enroll in courses to access course materials.',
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
                icon: Icons.folder_open_outlined,
                message: 'No enrolled courses found.',
              );
            }

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _selectedType == 'all',
                        onSelected: (_) =>
                            setState(() => _selectedType = 'all'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ...MaterialTypes.all.map(
                        (type) => Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.sm),
                          child: ChoiceChip(
                            label: Text(MaterialTypes.label(type)),
                            selected: _selectedType == type,
                            onSelected: (_) =>
                                setState(() => _selectedType = type),
                          ),
                        ),
                      ),
                      ChoiceChip(
                        label: const Text('Classroom Codes'),
                        selected: _selectedType == 'classroom',
                        onSelected: (_) =>
                            setState(() => _selectedType = 'classroom'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (_selectedType == 'all' || _selectedType == 'classroom') ...[
                  const SectionHeader(title: 'Google Classroom Codes'),
                  ..._buildClassroomCards(context, courses, theme),
                ],
                if (_selectedType != 'classroom') ...[
                  for (final type in MaterialTypes.all)
                    if (_selectedType == 'all' || _selectedType == type) ...[
                      SectionHeader(title: MaterialTypes.label(type)),
                      ..._buildMaterialsByType(context, courses, type, theme),
                    ],
                ],
              ],
            );
          },
        );
      },
    );
  }

  List<Widget> _buildClassroomCards(
    BuildContext context,
    List<CourseModel> courses,
    ThemeData theme,
  ) {
    final withCodes =
        courses.where((c) => c.classroomCode.trim().isNotEmpty).toList();
    if (withCodes.isEmpty) {
      return [
        AppCard(
          child: Text(
            'No Google Classroom codes provided yet.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ];
    }

    return withCodes.map((course) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              const Icon(Icons.class_outlined, size: 20),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${course.code} — ${course.name}',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Code: ${course.classroomCode}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Copy classroom code',
                icon: const Icon(Icons.copy, size: 20),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: course.classroomCode),
                  );
                  if (context.mounted) {
                    AppUtils.showSuccessSnackBar(
                      context,
                      'Copied ${course.code} classroom code.',
                    );
                  }
                },
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildMaterialsByType(
    BuildContext context,
    List<CourseModel> courses,
    String type,
    ThemeData theme,
  ) {
    final items = <({CourseModel course, CourseMaterial material})>[];
    for (final course in courses) {
      for (final material in course.materials) {
        if (material.type == type) {
          items.add((course: course, material: material));
        }
      }
    }

    if (items.isEmpty) {
      return [
        AppCard(
          child: Text(
            'No ${MaterialTypes.label(type).toLowerCase()} provided yet.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ];
    }

    return items.map((entry) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: AppCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          onTap: () => AppUtils.openExternalUrl(context, entry.material.url),
          child: Row(
            children: [
              Icon(_materialIcon(type), size: 20),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.material.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${entry.course.code} • ${entry.course.name}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.open_in_new, size: 18),
            ],
          ),
        ),
      );
    }).toList();
  }

  IconData _materialIcon(String type) {
    switch (type) {
      case MaterialTypes.slide:
        return Icons.slideshow_outlined;
      case MaterialTypes.question:
        return Icons.help_outline;
      case MaterialTypes.book:
      default:
        return Icons.menu_book_outlined;
    }
  }
}
