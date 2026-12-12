import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/assignment_model.dart';
import '../../models/course_model.dart';
import '../../models/submission_model.dart';
import '../../models/user_model.dart';
import '../../services/assignment_service.dart';

class TeacherAssignmentsScreen extends StatefulWidget {
  const TeacherAssignmentsScreen({
    super.key,
    required this.course,
    required this.students,
  });

  final CourseModel course;
  final List<UserModel> students;

  @override
  State<TeacherAssignmentsScreen> createState() =>
      _TeacherAssignmentsScreenState();
}

class _TeacherAssignmentsScreenState extends State<TeacherAssignmentsScreen> {
  final _service = AssignmentService();
  int _retrySeed = 0;

  Future<void> _showFormDialog(
    UserModel teacher, {
    AssignmentModel? existing,
  }) async {
    final formKey = GlobalKey<FormState>();
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final linksCtrl = TextEditingController(
      text: existing?.materialLinks.join('\n') ?? '',
    );
    var deadline =
        existing?.deadline ?? DateTime.now().add(const Duration(days: 7));
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'New Assignment' : 'Edit Assignment'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (v) =>
                          AppUtils.validateRequired(v, label: 'Title'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration:
                          const InputDecoration(labelText: 'Description'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: deadline,
                          firstDate: DateTime.now()
                              .subtract(const Duration(days: 30)),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (date == null || !context.mounted) return;
                        final time = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay.fromDateTime(deadline),
                        );
                        setDialogState(() {
                          deadline = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time?.hour ?? 23,
                            time?.minute ?? 59,
                          );
                        });
                      },
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: Text('Due: ${AppUtils.formatDateTime(deadline)}'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: linksCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Material links (one URL per line)',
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
              label: existing == null ? 'Create' : 'Save',
              isLoading: isSaving,
              expand: false,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                setDialogState(() => isSaving = true);
                try {
                  final links = linksCtrl.text
                      .split('\n')
                      .map((l) => l.trim())
                      .where((l) => l.isNotEmpty)
                      .toList();
                  final model = AssignmentModel(
                    id: existing?.id ?? '',
                    courseId: widget.course.id,
                    title: titleCtrl.text.trim(),
                    description: descCtrl.text.trim(),
                    deadline: deadline,
                    materialLinks: links,
                    createdBy: existing?.createdBy ?? teacher.uid,
                    createdAt: existing?.createdAt ?? DateTime.now(),
                  );
                  if (existing == null) {
                    await _service.createAssignment(
                      model,
                      courseCode: widget.course.code,
                    );
                  } else {
                    await _service.updateAssignment(model);
                  }
                  if (dialogContext.mounted) Navigator.of(dialogContext).pop();
                } catch (_) {
                  if (mounted) {
                    AppUtils.showErrorSnackBar(
                      this.context,
                      'Failed to save assignment.',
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

    titleCtrl.dispose();
    descCtrl.dispose();
    linksCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final teacher = context.watch<UserModel>();

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: Text('${widget.course.code} Assignments')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showFormDialog(teacher),
          icon: const Icon(Icons.add),
          label: const Text('New Assignment'),
        ),
        body: SafeArea(
          child: StreamBuilder<List<AssignmentModel>>(
            key: ValueKey(_retrySeed),
            stream: _service.watchCourseAssignments(widget.course.id),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (snap.hasError) {
                return ErrorState(
                  message: 'Could not load assignments.',
                  retry: () => setState(() => _retrySeed++),
                );
              }
              final items = snap.data ?? const <AssignmentModel>[];
              if (items.isEmpty) {
                return const EmptyState(
                  icon: Icons.assignment_outlined,
                  message: 'No assignments created yet.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  88,
                ),
                itemCount: items.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final a = items[index];
                  return EventTile(
                    type: EventTypes.assignment,
                    title: a.title,
                    courseName: widget.course.code,
                    dateTime: a.deadline,
                    note: a.description,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => TeacherSubmissionsScreen(
                          assignment: a,
                          students: widget.students,
                        ),
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: 'Edit',
                      icon: const Icon(Icons.edit_outlined),
                      onPressed: () => _showFormDialog(teacher, existing: a),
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

class TeacherSubmissionsScreen extends StatelessWidget {
  const TeacherSubmissionsScreen({
    super.key,
    required this.assignment,
    required this.students,
  });

  final AssignmentModel assignment;
  final List<UserModel> students;

  @override
  Widget build(BuildContext context) {
    final service = AssignmentService();
    final studentsById = {for (final s in students) s.uid: s};

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: Text(assignment.title)),
        body: SafeArea(
          child: StreamBuilder<List<SubmissionModel>>(
            stream: service.watchSubmissionsForAssignment(assignment.id),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (snap.hasError) {
                return const ErrorState(message: 'Could not load submissions.');
              }
              final subs = snap.data ?? const <SubmissionModel>[];
              if (subs.isEmpty) {
                return const EmptyState(
                  icon: Icons.inbox_outlined,
                  message: 'No student submissions yet.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: subs.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final sub = subs[index];
                  final student = studentsById[sub.studentId];
                  final isLate = sub.submittedAt.isAfter(assignment.deadline);

                  return AppCard(
                    onTap: () => AppUtils.openExternalUrl(context, sub.link),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                student?.name ?? sub.studentId,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Submitted ${AppUtils.formatDateTime(sub.submittedAt)}',
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                              if (sub.note != null) ...[
                                const SizedBox(height: AppSpacing.xs),
                                Text(sub.note!),
                              ],
                            ],
                          ),
                        ),
                        if (isLate)
                          const StatusBadge(
                            status: AttendanceStatus.absent,
                            label: 'Late',
                          ),
                        const SizedBox(width: AppSpacing.xs),
                        const Icon(Icons.open_in_new, size: 18),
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
