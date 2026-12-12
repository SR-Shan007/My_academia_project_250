import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/grading.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/result_model.dart';
import '../../models/user_model.dart';
import '../../services/result_service.dart';

class TeacherResultsEntryScreen extends StatefulWidget {
  const TeacherResultsEntryScreen({
    super.key,
    required this.course,
    required this.students,
  });

  final CourseModel course;
  final List<UserModel> students;

  @override
  State<TeacherResultsEntryScreen> createState() =>
      _TeacherResultsEntryScreenState();
}

class _TeacherResultsEntryScreenState extends State<TeacherResultsEntryScreen> {
  final _service = ResultService();
  int _retrySeed = 0;

  Future<void> _openEntryDialog(
    UserModel teacher,
    UserModel student,
    ResultModel? existing,
  ) async {
    final formKey = GlobalKey<FormState>();
    final assignCtrl =
        TextEditingController(text: existing?.assignment?.toString() ?? '');
    final ctCtrl =
        TextEditingController(text: existing?.classTest?.toString() ?? '');
    final midCtrl =
        TextEditingController(text: existing?.midterm?.toString() ?? '');
    final finalCtrl =
        TextEditingController(text: existing?.finalExam?.toString() ?? '');
    var isSaving = false;

    GradeOutcome computeCurrent() => Grading.evaluate(
          assignment: double.tryParse(assignCtrl.text.trim()),
          classTest: double.tryParse(ctCtrl.text.trim()),
          midterm: double.tryParse(midCtrl.text.trim()),
          finalExam: double.tryParse(finalCtrl.text.trim()),
        );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          final live = computeCurrent();
          Future<void> save(bool submit) async {
            if (!formKey.currentState!.validate()) return;
            setDialogState(() => isSaving = true);
            try {
              await _service.saveTeacherResult(
                courseId: widget.course.id,
                courseCode: widget.course.code,
                studentId: student.uid,
                semesterId: widget.course.semesterId,
                teacherUid: teacher.uid,
                assignment: double.tryParse(assignCtrl.text.trim()),
                classTest: double.tryParse(ctCtrl.text.trim()),
                midterm: double.tryParse(midCtrl.text.trim()),
                finalExam: double.tryParse(finalCtrl.text.trim()),
                submitForApproval: submit,
              );
              if (dialogContext.mounted) Navigator.of(dialogContext).pop();
              if (mounted) {
                AppUtils.showSuccessSnackBar(
                  this.context,
                  submit ? 'Submitted for admin approval.' : 'Draft saved.',
                );
              }
            } catch (_) {
              if (mounted) {
                AppUtils.showErrorSnackBar(
                  this.context,
                  'Failed to save marks.',
                );
              }
            } finally {
              if (dialogContext.mounted) {
                setDialogState(() => isSaving = false);
              }
            }
          }

          return AlertDialog(
            title: Text(student.name),
            content: SizedBox(
              width: 380,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (existing?.rejectionNote != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.errorContainer,
                            borderRadius: BorderRadius.circular(AppRadii.card),
                          ),
                          child: Text(
                            'Admin note: ${existing!.rejectionNote}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      TextFormField(
                        controller: assignCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Assignment (0–10)',
                        ),
                        onChanged: (_) => setDialogState(() {}),
                        validator: (v) => AppUtils.validateNumberRange(
                          v,
                          min: 0,
                          max: Grading.assignmentWeight,
                          optional: true,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextFormField(
                        controller: ctCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Class Test (0–20)',
                        ),
                        onChanged: (_) => setDialogState(() {}),
                        validator: (v) => AppUtils.validateNumberRange(
                          v,
                          min: 0,
                          max: Grading.classTestWeight,
                          optional: true,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextFormField(
                        controller: midCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Midterm (0–30)',
                        ),
                        onChanged: (_) => setDialogState(() {}),
                        validator: (v) => AppUtils.validateNumberRange(
                          v,
                          min: 0,
                          max: Grading.midtermWeight,
                          optional: true,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextFormField(
                        controller: finalCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Final Exam (0–40)',
                        ),
                        onChanged: (_) => setDialogState(() {}),
                        validator: (v) => AppUtils.validateNumberRange(
                          v,
                          min: 0,
                          max: Grading.finalExamWeight,
                          optional: true,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppCard(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Total: ${live.total.toStringAsFixed(1)}'),
                            Text(
                              'Grade: ${live.grade} (${live.gradePoint.toStringAsFixed(2)})',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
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
              OutlinedButton(
                onPressed: isSaving ? null : () => save(false),
                child: const Text('Save Draft'),
              ),
              PrimaryButton(
                label: 'Submit',
                isLoading: isSaving,
                expand: false,
                onPressed: () => save(true),
              ),
            ],
          );
        },
      ),
    );

    assignCtrl.dispose();
    ctCtrl.dispose();
    midCtrl.dispose();
    finalCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final teacher = context.watch<UserModel>();

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: Text('${widget.course.code} Results')),
        body: SafeArea(
          child: widget.students.isEmpty
              ? const EmptyState(
                  icon: Icons.people_outline,
                  message: 'No students enrolled in this course.',
                )
              : StreamBuilder<List<ResultModel>>(
                  key: ValueKey(_retrySeed),
                  stream: _service.watchCourseResults(widget.course.id),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const LoadingView();
                    }
                    if (snap.hasError) {
                      return ErrorState(
                        message: 'Could not load results.',
                        retry: () => setState(() => _retrySeed++),
                      );
                    }
                    final byStudent = {
                      for (final r in snap.data ?? const <ResultModel>[])
                        r.studentId: r,
                    };

                    return ListView.separated(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      itemCount: widget.students.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final student = widget.students[index];
                        final res = byStudent[student.uid];
                        final editable = res == null || res.isEditableByTeacher;

                        return AppCard(
                          onTap: editable
                              ? () => _openEntryDialog(teacher, student, res)
                              : null,
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      student.name,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleMedium,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      res == null
                                          ? 'Not entered yet'
                                          : 'Total: ${res.total.toStringAsFixed(1)} • ${res.grade} (${res.gradePoint.toStringAsFixed(2)})',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                    if (res?.rejectionNote != null) ...[
                                      const SizedBox(height: AppSpacing.xs),
                                      Text(
                                        'Rejected: ${res!.rejectionNote}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .error,
                                            ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              StatusBadge(
                                status: res?.status ?? ResultStatus.draft,
                              ),
                              if (editable) ...[
                                const SizedBox(width: AppSpacing.xs),
                                const Icon(Icons.edit_outlined, size: 18),
                              ],
                            ],
                          ),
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
