import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/routine_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/routine_service.dart';
import '../../services/semester_service.dart';
import 'course_manage_screen.dart';

class TeacherMyCoursesTab extends StatefulWidget {
  const TeacherMyCoursesTab({super.key});

  @override
  State<TeacherMyCoursesTab> createState() => _TeacherMyCoursesTabState();
}

class _TeacherMyCoursesTabState extends State<TeacherMyCoursesTab> {
  final _courseService = CourseService();
  final _semesterService = SemesterService();
  final _routineService = RoutineService();
  int _retrySeed = 0;

  Future<void> _showAddCourseDialog(
    UserModel teacher,
    List<SemesterModel> semesters,
  ) async {
    if (semesters.isEmpty) {
      AppUtils.showErrorSnackBar(
        context,
        'Ask an admin to create a semester first.',
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final creditCtrl = TextEditingController(text: '3');
    final batchCtrl = TextEditingController();
    final classroomCtrl = TextEditingController();
    final deptCtrl = TextEditingController(text: teacher.department);
    var selectedSemId = semesters
        .firstWhere((s) => s.isActive, orElse: () => semesters.first)
        .id;
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Course'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: codeCtrl,
                      decoration: const InputDecoration(labelText: 'Course code'),
                      validator: (v) =>
                          AppUtils.validateRequired(v, label: 'Course code'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Course name'),
                      validator: (v) =>
                          AppUtils.validateRequired(v, label: 'Course name'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: creditCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Credit'),
                      validator: (v) => AppUtils.validateNumberRange(
                        v,
                        min: 0.5,
                        max: 10,
                        label: 'Credit',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: selectedSemId,
                      decoration: const InputDecoration(labelText: 'Semester'),
                      items: semesters
                          .map(
                            (s) => DropdownMenuItem<String>(
                              value: s.id,
                              child: Text(s.name),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => selectedSemId = v);
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: batchCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Batch (e.g. 2023)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: deptCtrl,
                      decoration: const InputDecoration(labelText: 'Department'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: classroomCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Google Classroom code (optional)',
                      ),
                    ),
                  ],
                ),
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
              label: 'Create',
              isLoading: isSaving,
              expand: false,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                setDialogState(() => isSaving = true);
                try {
                  final course = CourseModel(
                    id: '',
                    code: codeCtrl.text.trim(),
                    name: nameCtrl.text.trim(),
                    credit: double.parse(creditCtrl.text.trim()),
                    semesterId: selectedSemId,
                    teacherId: teacher.uid,
                    batch: batchCtrl.text.trim(),
                    classroomCode: classroomCtrl.text.trim(),
                    department: deptCtrl.text.trim(),
                    offered: true,
                    createdBy: teacher.uid,
                  );
                  await _courseService.createCourse(
                    course,
                    actorId: teacher.uid,
                  );
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                  if (mounted) {
                    AppUtils.showSuccessSnackBar(
                      this.context,
                      'Course created.',
                    );
                  }
                } catch (_) {
                  if (mounted) {
                    AppUtils.showErrorSnackBar(
                      this.context,
                      'Failed to create course.',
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

    codeCtrl.dispose();
    nameCtrl.dispose();
    creditCtrl.dispose();
    batchCtrl.dispose();
    classroomCtrl.dispose();
    deptCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return StreamBuilder<List<SemesterModel>>(
      key: ValueKey(_retrySeed),
      stream: _semesterService.watchAllSemesters(),
      builder: (context, semSnap) {
        final semesters = semSnap.data ?? const <SemesterModel>[];
        final semestersById = {for (final s in semesters) s.id: s};

        return StreamBuilder<List<CourseModel>>(
          stream: _courseService.watchTeacherCourses(user.uid),
          builder: (context, courseSnap) {
            if (courseSnap.connectionState == ConnectionState.waiting) {
              return const LoadingView(message: 'Loading your courses...');
            }
            if (courseSnap.hasError) {
              return ErrorState(
                message: 'Could not load your courses.',
                retry: () => setState(() => _retrySeed++),
              );
            }

            final courses = courseSnap.data ?? const <CourseModel>[];

            return StreamBuilder<List<RoutineModel>>(
              stream: _routineService.watchPublishedRoutines(),
              builder: (context, routineSnap) {
                final routines = routineSnap.data ?? const <RoutineModel>[];

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.sm,
                      ),
                      child: PrimaryButton(
                        label: 'Add course',
                        icon: Icons.add,
                        onPressed: () => _showAddCourseDialog(user, semesters),
                      ),
                    ),
                    Expanded(
                      child: courses.isEmpty
                          ? const EmptyState(
                              icon: Icons.class_outlined,
                              message: 'No courses assigned or created yet.',
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(AppSpacing.lg),
                              itemCount: courses.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: AppSpacing.sm),
                              itemBuilder: (context, index) {
                                final course = courses[index];
                                final semName =
                                    semestersById[course.semesterId]?.name ??
                                        '';
                                final courseRoutines = routines
                                    .where((r) => r.courseId == course.id)
                                    .toList();
                                final scheduleSummary = courseRoutines.isEmpty
                                    ? 'Schedule TBA'
                                    : courseRoutines
                                        .map(
                                          (r) =>
                                              '${r.dayOfWeek != null ? weekdayLabel(r.dayOfWeek!).substring(0, 3) : AppUtils.formatShortDate(r.date!)} ${r.startTime} (${r.room})',
                                        )
                                        .join(', ');

                                return AppCard(
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => CourseManageScreen(
                                        course: course,
                                        semesterName: semName,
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
                                              style:
                                                  theme.textTheme.titleMedium,
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.xs,
                                            ),
                                            Text(
                                              '${course.formattedCredit} credits'
                                              '${semName.isNotEmpty ? ' • $semName' : ''}',
                                              style: theme.textTheme.bodySmall,
                                            ),
                                            const SizedBox(
                                              height: AppSpacing.xs,
                                            ),
                                            Text(
                                              scheduleSummary,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                color: theme.colorScheme
                                                    .onSurfaceVariant,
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
                            ),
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
}
