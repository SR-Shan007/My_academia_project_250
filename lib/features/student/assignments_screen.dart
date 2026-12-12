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

class StudentAssignmentsScreen extends StatefulWidget {
  const StudentAssignmentsScreen({
    super.key,
    required this.enrolledCourseIds,
    required this.coursesById,
  });

  final Set<String> enrolledCourseIds;
  final Map<String, CourseModel> coursesById;

  @override
  State<StudentAssignmentsScreen> createState() =>
      _StudentAssignmentsScreenState();
}

class _StudentAssignmentsScreenState extends State<StudentAssignmentsScreen> {
  final _service = AssignmentService();
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: const Text('Assignments')),
        body: SafeArea(
          child: StreamBuilder<List<AssignmentModel>>(
            key: ValueKey(_retrySeed),
            stream: _service.watchAssignmentsForCourses(
              widget.enrolledCourseIds.toList(),
            ),
            builder: (context, assignSnap) {
              if (assignSnap.connectionState == ConnectionState.waiting) {
                return const LoadingView(message: 'Loading assignments...');
              }
              if (assignSnap.hasError) {
                return ErrorState(
                  message: 'Could not load assignments.',
                  retry: () => setState(() => _retrySeed++),
                );
              }

              final all = assignSnap.data ?? const <AssignmentModel>[];
              if (all.isEmpty) {
                return const EmptyState(
                  icon: Icons.assignment_outlined,
                  message: 'No assignments posted yet.',
                );
              }

              final active = all.where((a) => !a.isPastDeadline).toList();
              final past = all.where((a) => a.isPastDeadline).toList();

              return StreamBuilder<List<SubmissionModel>>(
                stream: _service.watchStudentSubmissions(user.uid),
                builder: (context, subSnap) {
                  final submittedById = {
                    for (final s in subSnap.data ?? const <SubmissionModel>[])
                      s.assignmentId: s,
                  };

                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      if (active.isNotEmpty) ...[
                        const SectionHeader(title: 'Active'),
                        ...active.map(
                          (a) => _buildTile(context, a, submittedById[a.id]),
                        ),
                      ],
                      if (past.isNotEmpty) ...[
                        const SectionHeader(title: 'Past'),
                        ...past.map(
                          (a) => _buildTile(context, a, submittedById[a.id]),
                        ),
                      ],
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

  Widget _buildTile(
    BuildContext context,
    AssignmentModel a,
    SubmissionModel? submission,
  ) {
    final course = widget.coursesById[a.courseId];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: EventTile(
        type: EventTypes.assignment,
        title: a.title,
        courseName: course != null ? '${course.code} — ${course.name}' : 'Course',
        dateTime: a.deadline,
        trailing: StatusBadge(
          status: submission != null
              ? AttendanceStatus.present
              : (a.isPastDeadline
                  ? AttendanceStatus.absent
                  : AttendanceStatus.leave),
          label: submission != null
              ? 'Submitted'
              : (a.isPastDeadline ? 'Missed' : 'Pending'),
        ),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => StudentAssignmentDetailScreen(
              assignment: a,
              courseName: course?.name ?? 'Course',
              existingSubmission: submission,
            ),
          ),
        ),
      ),
    );
  }
}

class StudentAssignmentDetailScreen extends StatefulWidget {
  const StudentAssignmentDetailScreen({
    super.key,
    required this.assignment,
    required this.courseName,
    this.existingSubmission,
  });

  final AssignmentModel assignment;
  final String courseName;
  final SubmissionModel? existingSubmission;

  @override
  State<StudentAssignmentDetailScreen> createState() =>
      _StudentAssignmentDetailScreenState();
}

class _StudentAssignmentDetailScreenState
    extends State<StudentAssignmentDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = AssignmentService();
  late final TextEditingController _linkCtrl;
  late final TextEditingController _noteCtrl;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _linkCtrl = TextEditingController(
      text: widget.existingSubmission?.link ?? '',
    );
    _noteCtrl = TextEditingController(
      text: widget.existingSubmission?.note ?? '',
    );
  }

  @override
  void dispose() {
    _linkCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  String _countdownText() {
    final diff = widget.assignment.deadline.difference(DateTime.now());
    if (diff.isNegative) return 'Deadline passed';
    if (diff.inDays > 0) return '${diff.inDays}d ${diff.inHours % 24}h left';
    if (diff.inHours > 0) return '${diff.inHours}h ${diff.inMinutes % 60}m left';
    return '${diff.inMinutes}m left';
  }

  Future<void> _submit(UserModel user) async {
    if (widget.assignment.isPastDeadline) {
      AppUtils.showErrorSnackBar(
        context,
        'Submission is closed because the deadline has passed.',
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final sub = SubmissionModel(
        id: SubmissionModel.docId(widget.assignment.id, user.uid),
        assignmentId: widget.assignment.id,
        courseId: widget.assignment.courseId,
        studentId: user.uid,
        link: _linkCtrl.text.trim(),
        submittedAt: DateTime.now(),
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      );
      await _service.submitAssignment(sub);
      if (mounted) {
        AppUtils.showSuccessSnackBar(context, 'Assignment submitted.');
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to submit assignment.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);
    final isPast = widget.assignment.isPastDeadline;

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: const Text('Assignment Detail')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.assignment.title,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${widget.courseName} • Due ${AppUtils.formatDateTime(widget.assignment.deadline)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    StatusBadge(
                      status: isPast
                          ? AttendanceStatus.absent
                          : AttendanceStatus.present,
                      label: _countdownText(),
                    ),
                    if (widget.assignment.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        widget.assignment.description,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.assignment.materialLinks.isNotEmpty) ...[
                const SectionHeader(title: 'Reference Links'),
                ...widget.assignment.materialLinks.map(
                  (url) => Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: AppCard(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      onTap: () => AppUtils.openExternalUrl(context, url),
                      child: Row(
                        children: [
                          const Icon(Icons.link, size: 18),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              url,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.open_in_new, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const SectionHeader(title: 'Your Submission'),
              AppCard(
                child: isPast
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Submission is closed (deadline has passed).',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                          if (widget.existingSubmission != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              'Submitted link: ${widget.existingSubmission!.link}',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ],
                      )
                    : Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _linkCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Submission file link (Drive/GitHub)',
                                hintText: 'https://...',
                              ),
                              validator: (v) =>
                                  AppUtils.validateUrl(v, label: 'Submission link'),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            TextFormField(
                              controller: _noteCtrl,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'Note (optional)',
                              ),
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            PrimaryButton(
                              label: widget.existingSubmission == null
                                  ? 'Submit Assignment'
                                  : 'Update Submission',
                              isLoading: _isSaving,
                              onPressed: () => _submit(user),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
