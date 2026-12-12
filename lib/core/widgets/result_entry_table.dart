import 'package:flutter/material.dart';

import '../../models/course_model.dart';
import '../../models/result_model.dart';
import '../../models/user_model.dart';
import '../../services/result_service.dart';
import '../constants.dart';
import '../grading.dart';
import '../theme.dart';
import '../utils.dart';
import 'app_card.dart';
import 'confirm_dialog.dart';
import 'empty_state.dart';
import 'error_state.dart';
import 'loading_view.dart';
import 'status_badge.dart';
import 'sticky_bottom_bar.dart';

/// Shared marks-entry table used by both Teacher and Admin result screens.
class ResultEntryTable extends StatefulWidget {
  const ResultEntryTable({
    super.key,
    required this.course,
    required this.students,
    required this.actorUid,
    required this.isAdmin,
    this.onUnsavedChanged,
  });

  final CourseModel course;
  final List<UserModel> students;
  final String actorUid;
  final bool isAdmin;
  final ValueChanged<bool>? onUnsavedChanged;

  @override
  State<ResultEntryTable> createState() => _ResultEntryTableState();
}

class _RowControllers {
  _RowControllers({
    String assign = '',
    String ct = '',
    String mid = '',
    String fin = '',
  })  : assign = TextEditingController(text: assign),
        ct = TextEditingController(text: ct),
        mid = TextEditingController(text: mid),
        fin = TextEditingController(text: fin);

  final TextEditingController assign;
  final TextEditingController ct;
  final TextEditingController mid;
  final TextEditingController fin;

  void dispose() {
    assign.dispose();
    ct.dispose();
    mid.dispose();
    fin.dispose();
  }
}

class _ResultEntryTableState extends State<ResultEntryTable> {
  final _service = ResultService();
  final Map<String, _RowControllers> _controllers = {};
  final Set<String> _dirtyStudents = {};
  final Map<String, int> _syncedTimestamps = {};

  int _retrySeed = 0;
  bool _isSaving = false;
  String _adminStatus = ResultStatus.draft;
  bool _adminStatusInitialized = false;

  static const _adminStatuses = [
    ResultStatus.draft,
    ResultStatus.approved,
    ResultStatus.published,
  ];

  bool get _hasUnsavedChanges => _dirtyStudents.isNotEmpty;

  @override
  void didUpdateWidget(covariant ResultEntryTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.course.id != widget.course.id) {
      _clearControllers();
      _dirtyStudents.clear();
      _syncedTimestamps.clear();
      _adminStatusInitialized = false;
      _notifyDirty();
    }
  }

  @override
  void dispose() {
    _clearControllers();
    super.dispose();
  }

  void _clearControllers() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    _controllers.clear();
  }

  void _notifyDirty() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onUnsavedChanged?.call(_hasUnsavedChanges);
      }
    });
  }

  String _fmtNum(double? v) {
    if (v == null) return '';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  }

  double? _parseOpt(TextEditingController c) => double.tryParse(c.text.trim());

  _RowControllers _controllersFor(String uid, ResultModel? existing) {
    final existingTs = existing?.updatedAt.millisecondsSinceEpoch ?? -1;
    final ctrl = _controllers[uid];
    if (ctrl == null) {
      final created = _RowControllers(
        assign: _fmtNum(existing?.assignment),
        ct: _fmtNum(existing?.classTest),
        mid: _fmtNum(existing?.midterm),
        fin: _fmtNum(existing?.finalExam),
      );
      _controllers[uid] = created;
      _syncedTimestamps[uid] = existingTs;
      return created;
    }

    // Sync external updates only when this row has no local unsaved edits.
    if (!_dirtyStudents.contains(uid) && _syncedTimestamps[uid] != existingTs) {
      ctrl.assign.text = _fmtNum(existing?.assignment);
      ctrl.ct.text = _fmtNum(existing?.classTest);
      ctrl.mid.text = _fmtNum(existing?.midterm);
      ctrl.fin.text = _fmtNum(existing?.finalExam);
      _syncedTimestamps[uid] = existingTs;
    }
    return ctrl;
  }

  void _markDirty(String uid) {
    final wasDirty = _hasUnsavedChanges;
    setState(() {
      _dirtyStudents.add(uid);
    });
    if (!wasDirty) _notifyDirty();
  }

  String _summaryStatus(
    List<UserModel> students,
    Map<String, ResultModel> byStudent,
  ) {
    if (byStudent.isEmpty) return ResultStatus.draft;
    final statuses = students
        .map((s) => byStudent[s.uid]?.status ?? ResultStatus.draft)
        .toSet();
    if (statuses.contains(ResultStatus.rejected)) return ResultStatus.rejected;
    if (statuses.length == 1) return statuses.first;
    if (statuses.contains(ResultStatus.published) &&
        !statuses.contains(ResultStatus.draft) &&
        !statuses.contains(ResultStatus.submitted)) {
      return ResultStatus.published;
    }
    if (statuses.contains(ResultStatus.approved)) return ResultStatus.approved;
    if (statuses.contains(ResultStatus.submitted)) return ResultStatus.submitted;
    return ResultStatus.draft;
  }

  String? _firstRejectionNote(
    List<UserModel> students,
    Map<String, ResultModel> byStudent,
  ) {
    for (final s in students) {
      final r = byStudent[s.uid];
      if (r != null &&
          r.status == ResultStatus.rejected &&
          r.rejectionNote != null &&
          r.rejectionNote!.trim().isNotEmpty) {
        return r.rejectionNote!.trim();
      }
    }
    return null;
  }

  String? _validateRows(List<UserModel> targetStudents) {
    for (final student in targetStudents) {
      final c = _controllers[student.uid];
      if (c == null) continue;
      final checks = [
        ('Assignment marks', c.assign.text, Grading.assignmentWeight),
        ('Class Test', c.ct.text, Grading.classTestWeight),
        ('Midterm', c.mid.text, Grading.midtermWeight),
        ('Final', c.fin.text, Grading.finalExamWeight),
      ];
      for (final (label, raw, max) in checks) {
        final err = AppUtils.validateNumberRange(
          raw,
          min: 0,
          max: max,
          optional: true,
          label: label,
        );
        if (err != null) {
          return '${student.studentId ?? student.name} — $label: $err';
        }
      }
    }
    return null;
  }

  Future<void> _saveAll({
    required List<UserModel> sortedStudents,
    required Map<String, ResultModel> byStudent,
    required bool submitForApproval,
  }) async {
    final targetStudents = widget.isAdmin
        ? sortedStudents
        : sortedStudents.where((s) {
            final existing = byStudent[s.uid];
            return existing == null || existing.isEditableByTeacher;
          }).toList();

    if (targetStudents.isEmpty) {
      AppUtils.showErrorSnackBar(context, 'No editable rows to save.');
      return;
    }

    final validationError = _validateRows(targetStudents);
    if (validationError != null) {
      AppUtils.showErrorSnackBar(context, validationError);
      return;
    }

    if (!widget.isAdmin && submitForApproval) {
      final confirmed = await ConfirmDialog.show(
        context,
        title: 'Submit for Approval',
        message:
            'Submit ${widget.course.code} marks for admin approval? Rows will become read-only while under review.',
        confirmLabel: 'Submit',
      );
      if (!confirmed || !mounted) return;
    }

    final entries = targetStudents.map((s) {
      final c = _controllersFor(s.uid, byStudent[s.uid]);
      return ResultMarkInput(
        studentId: s.uid,
        assignment: _parseOpt(c.assign),
        classTest: _parseOpt(c.ct),
        midterm: _parseOpt(c.mid),
        finalExam: _parseOpt(c.fin),
      );
    }).toList();

    setState(() => _isSaving = true);
    try {
      if (widget.isAdmin) {
        await _service.saveAdminResultsBatch(
          courseId: widget.course.id,
          courseCode: widget.course.code,
          semesterId: widget.course.semesterId,
          adminUid: widget.actorUid,
          entries: entries,
          status: _adminStatus,
        );
      } else {
        await _service.saveTeacherResultsBatch(
          courseId: widget.course.id,
          courseCode: widget.course.code,
          semesterId: widget.course.semesterId,
          teacherUid: widget.actorUid,
          entries: entries,
          submitForApproval: submitForApproval,
        );
      }

      if (mounted) {
        setState(() {
          _dirtyStudents.clear();
        });
        _notifyDirty();
        AppUtils.showSuccessSnackBar(
          context,
          widget.isAdmin
              ? 'Results saved ($_adminStatus).'
              : (submitForApproval ? 'Submitted for approval' : 'Draft saved'),
        );
      }
    } catch (e) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to save: $e');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.students.isEmpty) {
      return const EmptyState(
        icon: Icons.people_outline,
        message: 'No students enrolled in this course.',
      );
    }

    final sortedStudents = List<UserModel>.from(widget.students)
      ..sort(UserModel.compareByStudentId);

    return StreamBuilder<List<ResultModel>>(
      key: ValueKey('${widget.course.id}_$_retrySeed'),
      stream: _service.watchCourseResults(widget.course.id),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading marks...');
        }
        if (snap.hasError) {
          return ErrorState(
            message: 'Could not load results. Please try again.',
            error: snap.error,
            retry: () => setState(() => _retrySeed++),
          );
        }

        final byStudent = {
          for (final r in snap.data ?? const <ResultModel>[]) r.studentId: r,
        };

        for (final s in sortedStudents) {
          _controllersFor(s.uid, byStudent[s.uid]);
        }

        final summaryStatus = _summaryStatus(sortedStudents, byStudent);
        if (widget.isAdmin && !_adminStatusInitialized) {
          _adminStatus = _adminStatuses.contains(summaryStatus)
              ? summaryStatus
              : ResultStatus.draft;
          _adminStatusInitialized = true;
        }

        final rejectionNote = _firstRejectionNote(sortedStudents, byStudent);
        final hasEditableTeacherRows = sortedStudents.any((s) {
          final existing = byStudent[s.uid];
          return existing == null || existing.isEditableByTeacher;
        });

        final theme = Theme.of(context);
        final colorScheme = theme.colorScheme;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top status badge + unsaved indicator
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Status:',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  StatusBadge(status: summaryStatus),
                  if (_hasUnsavedChanges)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.tertiaryContainer,
                        borderRadius: BorderRadius.circular(AppRadii.chip),
                      ),
                      child: Text(
                        'Unsaved changes',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onTertiaryContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (rejectionNote != null)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(AppRadii.card),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline,
                      size: 18,
                      color: colorScheme.onErrorContainer,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Admin note: $rejectionNote',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onErrorContainer,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            // Scrollable marks table
            Expanded(
              child: AppCard(
                padding: EdgeInsets.zero,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: 820,
                    child: Column(
                      children: [
                        const _HeaderRow(),
                        const Divider(height: 1),
                        Expanded(
                          child: ListView.separated(
                            itemCount: sortedStudents.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final student = sortedStudents[index];
                              final existing = byStudent[student.uid];
                              final ctrl = _controllersFor(student.uid, existing);
                              final editable = widget.isAdmin ||
                                  existing == null ||
                                  existing.isEditableByTeacher;

                              final live = Grading.evaluate(
                                assignment: _parseOpt(ctrl.assign),
                                classTest: _parseOpt(ctrl.ct),
                                midterm: _parseOpt(ctrl.mid),
                                finalExam: _parseOpt(ctrl.fin),
                              );

                              return Container(
                                color: editable
                                    ? null
                                    : colorScheme.surfaceContainerHighest
                                        .withAlpha(70),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.md,
                                  vertical: AppSpacing.sm,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        SizedBox(
                                          width: 110,
                                          child: Text(
                                            student.studentId ?? '-',
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w500,
                                              fontFeatures:
                                                  AppTheme.tabularFigures,
                                              color: editable
                                                  ? null
                                                  : colorScheme
                                                      .onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                        SizedBox(
                                          width: 160,
                                          child: Text(
                                            student.name,
                                            overflow: TextOverflow.ellipsis,
                                            style: editable
                                                ? null
                                                : TextStyle(
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                          ),
                                        ),
                                        _MarkField(
                                          controller: ctrl.assign,
                                          enabled: editable && !_isSaving,
                                          onChanged: () =>
                                              _markDirty(student.uid),
                                        ),
                                        const SizedBox(width: 8),
                                        _MarkField(
                                          controller: ctrl.ct,
                                          enabled: editable && !_isSaving,
                                          onChanged: () =>
                                              _markDirty(student.uid),
                                        ),
                                        const SizedBox(width: 8),
                                        _MarkField(
                                          controller: ctrl.mid,
                                          enabled: editable && !_isSaving,
                                          onChanged: () =>
                                              _markDirty(student.uid),
                                        ),
                                        const SizedBox(width: 8),
                                        _MarkField(
                                          controller: ctrl.fin,
                                          enabled: editable && !_isSaving,
                                          onChanged: () =>
                                              _markDirty(student.uid),
                                        ),
                                        const SizedBox(width: 12),
                                        SizedBox(
                                          width: 64,
                                          child: Text(
                                            live.total.toStringAsFixed(1),
                                            textAlign: TextAlign.right,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              fontFeatures:
                                                  AppTheme.tabularFigures,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        SizedBox(
                                          width: 84,
                                          child: _GradeChip(
                                            grade: live.grade,
                                            gradePoint: live.gradePoint,
                                          ),
                                        ),
                                        Expanded(
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: StatusBadge(
                                              status: existing?.status ??
                                                  ResultStatus.draft,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (!widget.isAdmin &&
                                        existing?.rejectionNote != null &&
                                        existing!.rejectionNote!
                                            .trim()
                                            .isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          'Admin note: ${existing.rejectionNote}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            color: colorScheme.error,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            // Sticky bottom bar (always visible outside scrolling table)
            StickyBottomBar(
              child: widget.isAdmin
                  ? Row(
                      children: [
                        SizedBox(
                          width: 160,
                          child: DropdownButtonFormField<String>(
                            initialValue: _adminStatus,
                            isDense: true,
                            decoration: const InputDecoration(
                              labelText: 'Save as status',
                              isDense: true,
                            ),
                            items: _adminStatuses
                                .map(
                                  (s) => DropdownMenuItem<String>(
                                    value: s,
                                    child: Text(
                                      '${s[0].toUpperCase()}${s.substring(1)}',
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: _isSaving
                                ? null
                                : (v) {
                                    if (v != null) {
                                      setState(() => _adminStatus = v);
                                    }
                                  },
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _isSaving
                                ? null
                                : () => _saveAll(
                                      sortedStudents: sortedStudents,
                                      byStudent: byStudent,
                                      submitForApproval: false,
                                    ),
                            icon: _isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: Text(_isSaving ? 'Saving...' : 'Save'),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: (_isSaving || !hasEditableTeacherRows)
                                ? null
                                : () => _saveAll(
                                      sortedStudents: sortedStudents,
                                      byStudent: byStudent,
                                      submitForApproval: false,
                                    ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Save draft'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: FilledButton(
                            onPressed: (_isSaving || !hasEditableTeacherRows)
                                ? null
                                : () => _saveAll(
                                      sortedStudents: sortedStudents,
                                      byStudent: byStudent,
                                      submitForApproval: true,
                                    ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text('Submit for approval'),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text('Reg. No.', style: style)),
          SizedBox(width: 160, child: Text('Student', style: style)),
          SizedBox(width: 82, child: Text('Assign (10)', style: style)),
          const SizedBox(width: 8),
          SizedBox(width: 82, child: Text('CT (20)', style: style)),
          const SizedBox(width: 8),
          SizedBox(width: 82, child: Text('Mid (30)', style: style)),
          const SizedBox(width: 8),
          SizedBox(width: 82, child: Text('Final (40)', style: style)),
          const SizedBox(width: 12),
          SizedBox(width: 64, child: Text('Total', style: style)),
          SizedBox(width: 92, child: Text('Grade', style: style)),
          Expanded(child: Text('Status', style: style)),
        ],
      ),
    );
  }
}

class _GradeChip extends StatelessWidget {
  const _GradeChip({
    required this.grade,
    required this.gradePoint,
  });

  final String grade;
  final double gradePoint;

  @override
  Widget build(BuildContext context) {
    final color = switch (grade) {
      'A+' || 'A' || 'A-' => AppColors.success,
      'B+' || 'B' || 'B-' => AppColors.info,
      'C+' || 'C' => AppColors.warning,
      'D' => AppColors.warning,
      _ => AppColors.danger,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Text(
        '$grade (${gradePoint.toStringAsFixed(2)})',
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontFeatures: AppTheme.tabularFigures,
            ),
      ),
    );
  }
}

class _MarkField extends StatelessWidget {
  const _MarkField({
    required this.controller,
    required this.enabled,
    required this.onChanged,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 82,
      child: TextField(
        controller: controller,
        enabled: enabled,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontFeatures: AppTheme.tabularFigures,
            ),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: const InputDecoration(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        ),
        onChanged: (_) => onChanged(),
      ),
    );
  }
}
