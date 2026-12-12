import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/user_model.dart';
import '../../services/config_service.dart';
import '../../services/course_service.dart';
import '../../services/user_service.dart';

class TeacherResultsTab extends StatefulWidget {
  const TeacherResultsTab({super.key});

  @override
  State<TeacherResultsTab> createState() => _TeacherResultsTabState();
}

class _TeacherResultsTabState extends State<TeacherResultsTab> {
  final _courseService = CourseService();
  final _configService = ConfigService();
  int _retrySeed = 0;

  Future<void> _editResultUrl(CourseModel course) async {
    final formKey = GlobalKey<FormState>();
    final urlCtrl = TextEditingController(text: course.resultUrl);
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Result Link — ${course.code}'),
          content: SizedBox(
            width: 380,
            child: Form(
              key: formKey,
              child: TextFormField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'Course Result URL',
                  hintText: 'https://results.university.edu/...',
                ),
                validator: AppUtils.validateOptionalUrl,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  isSaving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            PrimaryButton(
              label: 'Save',
              isLoading: isSaving,
              expand: false,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                setDialogState(() => isSaving = true);
                try {
                  await _courseService.updateCourseResultUrl(
                    courseId: course.id,
                    resultUrl: urlCtrl.text,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  if (mounted) {
                    AppUtils.showSuccessSnackBar(
                      this.context,
                      'Result link updated.',
                    );
                  }
                } catch (_) {
                  if (mounted) {
                    AppUtils.showErrorSnackBar(
                      this.context,
                      'Could not update result link.',
                    );
                  }
                } finally {
                  if (dialogContext.mounted) {
                    setDialogState(() => isSaving = false);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );

    urlCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        StreamBuilder<String>(
          stream: _configService.watchResultPortalUrl(),
          builder: (context, snapshot) {
            final portalUrl = snapshot.data ?? '';
            if (portalUrl.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: AppCard(
                child: Row(
                  children: [
                    const Icon(Icons.public_outlined),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'University Result Portal',
                            style: theme.textTheme.titleSmall,
                          ),
                          Text(
                            portalUrl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () =>
                          AppUtils.openExternalUrl(context, portalUrl),
                      icon: const Icon(Icons.open_in_new, size: 18),
                      label: const Text('Open'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SectionHeader(title: 'Course Result Links & Grades'),
        StreamBuilder<List<CourseModel>>(
          key: ValueKey(_retrySeed),
          stream: _courseService.watchTeacherCourses(user.uid),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingView(message: 'Loading course results...');
            }
            if (snapshot.hasError) {
              return ErrorState(
                message: 'Could not load courses.',
                retry: () => setState(() => _retrySeed++),
              );
            }

            final courses = snapshot.data ?? const <CourseModel>[];
            if (courses.isEmpty) {
              return const EmptyState(
                icon: Icons.assessment_outlined,
                message: 'No courses assigned to you yet.',
              );
            }

            return Column(
              children: courses.map((course) {
                final hasUrl = course.resultUrl.trim().isNotEmpty;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${course.code} — ${course.name}',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          hasUrl
                              ? course.resultUrl
                              : 'No result link provided yet.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            PrimaryButton(
                              label: 'View Result Link',
                              icon: Icons.open_in_new,
                              expand: false,
                              onPressed: hasUrl
                                  ? () => AppUtils.openExternalUrl(
                                        context,
                                        course.resultUrl,
                                      )
                                  : null,
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _editResultUrl(course),
                              icon: const Icon(Icons.link, size: 18),
                              label: Text(hasUrl ? 'Edit Link' : 'Add Link'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CourseGradesScreen(
                                      course: course,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.grade_outlined, size: 18),
                              label: const Text('Student Grades'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class CourseGradesScreen extends StatefulWidget {
  const CourseGradesScreen({
    super.key,
    required this.course,
  });

  final CourseModel course;

  @override
  State<CourseGradesScreen> createState() => _CourseGradesScreenState();
}

class _CourseGradesScreenState extends State<CourseGradesScreen> {
  final _courseService = CourseService();
  int _retrySeed = 0;

  Future<void> _editGrade(
    UserModel student,
    EnrollmentModel enrollment,
  ) async {
    final gradeCtrl = TextEditingController(text: enrollment.grade ?? '');
    final remarksCtrl = TextEditingController(text: enrollment.remarks ?? '');
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Grade — ${student.name}'),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: gradeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Grade / Result (e.g. A+, 3.75)',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: remarksCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Remarks (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  isSaving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            PrimaryButton(
              label: 'Save',
              isLoading: isSaving,
              expand: false,
              onPressed: () async {
                setDialogState(() => isSaving = true);
                try {
                  await _courseService.updateEnrollmentResult(
                    courseId: widget.course.id,
                    studentId: student.uid,
                    grade: gradeCtrl.text,
                    remarks: remarksCtrl.text,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  if (mounted) {
                    AppUtils.showSuccessSnackBar(
                      this.context,
                      'Grade saved for ${student.name}.',
                    );
                  }
                } catch (_) {
                  if (mounted) {
                    AppUtils.showErrorSnackBar(
                      this.context,
                      'Could not save grade.',
                    );
                  }
                } finally {
                  if (dialogContext.mounted) {
                    setDialogState(() => isSaving = false);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );

    gradeCtrl.dispose();
    remarksCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userService = context.read<UserService>();

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: Text('${widget.course.code} Student Grades')),
        body: SafeArea(
          child: StreamBuilder<List<EnrollmentModel>>(
            key: ValueKey(_retrySeed),
            stream: _courseService.watchEnrollmentsForCourse(widget.course.id),
            builder: (context, enrollSnap) {
              if (enrollSnap.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (enrollSnap.hasError) {
                return ErrorState(
                  message: 'Could not load enrollments.',
                  retry: () => setState(() => _retrySeed++),
                );
              }

              final enrollments = enrollSnap.data ?? const <EnrollmentModel>[];
              final enrollmentsByStudent = {
                for (final e in enrollments) e.studentId: e,
              };

              if (enrollments.isEmpty) {
                return const EmptyState(
                  icon: Icons.people_outline,
                  message: 'No students enrolled in this course yet.',
                );
              }

              return StreamBuilder<List<UserModel>>(
                stream: userService.watchAllUsers(),
                builder: (context, userSnap) {
                  if (userSnap.connectionState == ConnectionState.waiting) {
                    return const LoadingView();
                  }
                  if (userSnap.hasError) {
                    return ErrorState(
                      message: 'Could not load students.',
                      retry: () => setState(() => _retrySeed++),
                    );
                  }

                  final students = (userSnap.data ?? const <UserModel>[])
                      .where((u) => enrollmentsByStudent.containsKey(u.uid))
                      .toList();

                  return ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: students.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final student = students[index];
                      final enrollment = enrollmentsByStudent[student.uid]!;
                      return AppCard(
                        onTap: () => _editGrade(student, enrollment),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    student.name,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    student.studentId ?? student.email,
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            Chip(
                              label: Text(enrollment.grade ?? 'Not graded'),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            const Icon(Icons.edit_outlined, size: 18),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
