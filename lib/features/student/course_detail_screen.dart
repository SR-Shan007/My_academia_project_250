import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../services/course_service.dart';

class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({
    super.key,
    required this.courseId,
    this.enrollment,
  });

  final String courseId;
  final EnrollmentModel? enrollment;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final _courseService = CourseService();
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: const Text('Course Details')),
        body: SafeArea(
          child: StreamBuilder<CourseModel?>(
            key: ValueKey(_retrySeed),
            stream: _courseService.watchCourse(widget.courseId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (snapshot.hasError) {
                return ErrorState(
                  message: 'Could not load course details.',
                  retry: () => setState(() => _retrySeed++),
                );
              }
              final course = snapshot.data;
              if (course == null) {
                return const EmptyState(
                  icon: Icons.book_outlined,
                  message: 'This course is no longer available.',
                );
              }

              final grade = widget.enrollment?.grade;
              final remarks = widget.enrollment?.remarks;

              return ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(course.name, style: theme.textTheme.titleLarge),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '${course.code} • ${course.formattedCredit} credits',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            Chip(
                              avatar: const Icon(Icons.grade_outlined, size: 18),
                              label: Text(
                                grade != null
                                    ? 'Result / Grade: $grade'
                                    : 'Result / Grade: Pending',
                              ),
                            ),
                            if (remarks != null && remarks.isNotEmpty)
                              Chip(label: Text(remarks)),
                          ],
                        ),
                        if (course.classroomCode.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Google Classroom code: ${course.classroomCode}',
                                  style: theme.textTheme.bodyMedium,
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
                                      'Classroom code copied.',
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ],
                        if (course.resultUrl.isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          PrimaryButton(
                            label: 'Open Course Result',
                            icon: Icons.open_in_new,
                            onPressed: () => AppUtils.openExternalUrl(
                              context,
                              course.resultUrl,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (course.materials.isEmpty) ...[
                    const SizedBox(height: AppSpacing.xl),
                    const EmptyState(
                      icon: Icons.folder_open_outlined,
                      message: 'No course materials added yet.',
                    ),
                  ] else
                    ...MaterialTypes.all.expand(
                      (type) => _buildMaterialGroup(context, course, type),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMaterialGroup(
    BuildContext context,
    CourseModel course,
    String type,
  ) {
    final items = course.materials.where((m) => m.type == type).toList();
    if (items.isEmpty) return const [];

    return [
      SectionHeader(title: MaterialTypes.label(type)),
      ...items.map(
        (material) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            onTap: () => AppUtils.openExternalUrl(context, material.url),
            child: Row(
              children: [
                Icon(_materialIcon(type), size: 20),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    material.title,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
                const Icon(Icons.open_in_new, size: 18),
              ],
            ),
          ),
        ),
      ),
    ];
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
