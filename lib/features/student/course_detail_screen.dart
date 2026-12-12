import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/material_model.dart';
import '../../models/result_model.dart';
import '../../services/course_service.dart';
import '../../services/material_service.dart';
import 'assignments_screen.dart';
import 'results_screen.dart';

class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({
    super.key,
    required this.courseId,
    this.teacherName = '',
    this.semesterName = '',
    this.publishedResult,
  });

  final String courseId;
  final String teacherName;
  final String semesterName;
  final ResultModel? publishedResult;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final _courseService = CourseService();
  final _materialService = MaterialService();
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
            builder: (context, courseSnap) {
              if (courseSnap.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (courseSnap.hasError) {
                return ErrorState(
                  message: 'Could not load course details.',
                  retry: () => setState(() => _retrySeed++),
                );
              }
              final course = courseSnap.data;
              if (course == null) {
                return const EmptyState(
                  icon: Icons.book_outlined,
                  message: 'Course not found.',
                );
              }

              return StreamBuilder<List<MaterialModel>>(
                stream: _materialService.watchCourseMaterials(course.id),
                builder: (context, matSnap) {
                  final materials = matSnap.data ?? const <MaterialModel>[];

                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${course.code} — ${course.name}',
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${course.formattedCredit} credits'
                              '${widget.teacherName.isNotEmpty ? ' • ${widget.teacherName}' : ''}'
                              '${widget.semesterName.isNotEmpty ? ' • ${widget.semesterName}' : ''}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            if (widget.publishedResult != null) ...[
                              const SizedBox(height: AppSpacing.sm),
                              StatusBadge(
                                status: ResultStatus.published,
                                label:
                                    'Grade: ${widget.publishedResult!.grade} (${widget.publishedResult!.gradePoint.toStringAsFixed(2)})',
                              ),
                            ],
                            if (course.classroomCode.isNotEmpty) ...[
                              const SizedBox(height: AppSpacing.md),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Classroom code: ${course.classroomCode}',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Copy classroom code',
                                    icon: const Icon(Icons.copy, size: 20),
                                    onPressed: () async {
                                      await Clipboard.setData(
                                        ClipboardData(
                                          text: course.classroomCode,
                                        ),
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
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            StudentAssignmentsScreen(
                                          enrolledCourseIds: {course.id},
                                          coursesById: {course.id: course},
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(Icons.assignment_outlined,
                                        size: 18),
                                    label: const Text('Assignments'),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: () =>
                                        Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            StudentCourseResultScreen(
                                          course: course,
                                        ),
                                      ),
                                    ),
                                    icon: const Icon(Icons.grade_outlined,
                                        size: 18),
                                    label: const Text('Result'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (materials.isEmpty) ...[
                        const SizedBox(height: AppSpacing.xl),
                        const EmptyState(
                          icon: Icons.folder_open_outlined,
                          message: 'No course materials added yet.',
                        ),
                      ] else
                        ...MaterialTypes.all.expand(
                          (type) => _buildMaterialGroup(context, materials, type),
                        ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMaterialGroup(
    BuildContext context,
    List<MaterialModel> materials,
    String type,
  ) {
    final items = materials.where((m) => m.type == type).toList();
    if (items.isEmpty) return const [];

    return [
      SectionHeader(title: MaterialTypes.label(type)),
      ...items.map(
        (m) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
          child: AppCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            onTap: () => AppUtils.openExternalUrl(context, m.url),
            child: Row(
              children: [
                Icon(_materialIcon(type), size: 20),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    m.title,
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
      case MaterialTypes.note:
        return Icons.picture_as_pdf_outlined;
      case MaterialTypes.book:
        return Icons.menu_book_outlined;
      case MaterialTypes.question:
        return Icons.help_outline;
      case MaterialTypes.classroom:
        return Icons.class_outlined;
      case MaterialTypes.other:
      default:
        return Icons.link;
    }
  }
}
