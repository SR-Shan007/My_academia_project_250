import 'package:flutter/material.dart';

import '../constants.dart';
import '../grading.dart';
import '../utils.dart';
import '../../models/course_model.dart';
import '../../models/result_model.dart';
import '../../models/user_model.dart';
import '../../services/result_service.dart';
import 'app_card.dart';
import 'empty_state.dart';
import 'error_state.dart';
import 'loading_view.dart';
import 'status_badge.dart';

/// Shared marks-entry table used by both Teacher and Admin result screens.
class ResultEntryTable extends StatefulWidget {
  const ResultEntryTable({
    super.key,
    required this.course,
    required this.students,
    required this.actorUid,
    required this.isAdmin,
  });

  final CourseModel course;
  final List<UserModel> students;
  final String actorUid;
  final bool isAdmin;

  @override
  State<ResultEntryTable> createState() => _ResultEntryTableState();
}

class _ResultEntryTableState extends State<ResultEntryTable> {
  final _service = ResultService();
  int _retrySeed = 0;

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
            message: 'Could not load results: ${snap.error}',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final byStudent = {
          for (final r in snap.data ?? const <ResultModel>[]) r.studentId: r,
        };

        return AppCard(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: widget.isAdmin ? 1020 : 940,
              child: Column(
                children: [
                  _HeaderRow(isAdmin: widget.isAdmin),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.separated(
                      itemCount: sortedStudents.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final student = sortedStudents[index];
                        final existing = byStudent[student.uid];
                        return _ResultEntryRow(
                          key: ValueKey(
                            '${widget.course.id}_${student.uid}_${existing?.updatedAt.millisecondsSinceEpoch ?? 0}',
                          ),
                          course: widget.course,
                          student: student,
                          existing: existing,
                          actorUid: widget.actorUid,
                          isAdmin: widget.isAdmin,
                          service: _service,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow({required this.isAdmin});

  final bool isAdmin;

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
          SizedBox(width: 96, child: Text('Assign marks (10)', style: style)),
          const SizedBox(width: 8),
          SizedBox(width: 82, child: Text('CT (20)', style: style)),
          const SizedBox(width: 8),
          SizedBox(width: 82, child: Text('Mid (30)', style: style)),
          const SizedBox(width: 8),
          SizedBox(width: 82, child: Text('Final (40)', style: style)),
          const SizedBox(width: 12),
          SizedBox(width: 64, child: Text('Total', style: style)),
          SizedBox(width: 86, child: Text('Grade', style: style)),
          SizedBox(
            width: isAdmin ? 130 : 100,
            child: Text('Status', style: style),
          ),
          Expanded(child: Text('Action', style: style)),
        ],
      ),
    );
  }
}

class _ResultEntryRow extends StatefulWidget {
  const _ResultEntryRow({
    super.key,
    required this.course,
    required this.student,
    required this.existing,
    required this.actorUid,
    required this.isAdmin,
    required this.service,
  });

  final CourseModel course;
  final UserModel student;
  final ResultModel? existing;
  final String actorUid;
  final bool isAdmin;
  final ResultService service;

  @override
  State<_ResultEntryRow> createState() => _ResultEntryRowState();
}

class _ResultEntryRowState extends State<_ResultEntryRow> {
  late final TextEditingController _assignCtrl;
  late final TextEditingController _ctCtrl;
  late final TextEditingController _midCtrl;
  late final TextEditingController _finalCtrl;
  late String _adminStatus;
  bool _saving = false;

  static const _adminStatuses = [
    ResultStatus.draft,
    ResultStatus.approved,
    ResultStatus.published,
  ];

  @override
  void initState() {
    super.initState();
    final r = widget.existing;
    _assignCtrl = TextEditingController(text: _fmtNum(r?.assignment));
    _ctCtrl = TextEditingController(text: _fmtNum(r?.classTest));
    _midCtrl = TextEditingController(text: _fmtNum(r?.midterm));
    _finalCtrl = TextEditingController(text: _fmtNum(r?.finalExam));
    final currentStatus = r?.status ?? ResultStatus.draft;
    _adminStatus = _adminStatuses.contains(currentStatus)
        ? currentStatus
        : ResultStatus.approved;
  }

  @override
  void dispose() {
    _assignCtrl.dispose();
    _ctCtrl.dispose();
    _midCtrl.dispose();
    _finalCtrl.dispose();
    super.dispose();
  }

  String _fmtNum(double? v) {
    if (v == null) return '';
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  }

  double? _parseOpt(TextEditingController c) => double.tryParse(c.text.trim());

  String? _validateInputs() {
    final checks = [
      ('Assignment marks', _assignCtrl.text, Grading.assignmentWeight),
      ('Class Test', _ctCtrl.text, Grading.classTestWeight),
      ('Midterm', _midCtrl.text, Grading.midtermWeight),
      ('Final', _finalCtrl.text, Grading.finalExamWeight),
    ];
    for (final (label, raw, max) in checks) {
      final err = AppUtils.validateNumberRange(
        raw,
        min: 0,
        max: max,
        optional: true,
        label: label,
      );
      if (err != null) return '$label: $err';
    }
    return null;
  }

  Future<void> _save({bool submitForApproval = false}) async {
    final err = _validateInputs();
    if (err != null) {
      AppUtils.showErrorSnackBar(context, err);
      return;
    }

    setState(() => _saving = true);
    try {
      if (widget.isAdmin) {
        await widget.service.saveAdminResult(
          courseId: widget.course.id,
          courseCode: widget.course.code,
          studentId: widget.student.uid,
          semesterId: widget.course.semesterId,
          adminUid: widget.actorUid,
          assignment: _parseOpt(_assignCtrl),
          classTest: _parseOpt(_ctCtrl),
          midterm: _parseOpt(_midCtrl),
          finalExam: _parseOpt(_finalCtrl),
          status: _adminStatus,
        );
        if (mounted) {
          AppUtils.showSuccessSnackBar(
            context,
            'Saved ${widget.student.name} ($_adminStatus).',
          );
        }
      } else {
        await widget.service.saveTeacherResult(
          courseId: widget.course.id,
          courseCode: widget.course.code,
          studentId: widget.student.uid,
          semesterId: widget.course.semesterId,
          teacherUid: widget.actorUid,
          assignment: _parseOpt(_assignCtrl),
          classTest: _parseOpt(_ctCtrl),
          midterm: _parseOpt(_midCtrl),
          finalExam: _parseOpt(_finalCtrl),
          submitForApproval: submitForApproval,
        );
        if (mounted) {
          AppUtils.showSuccessSnackBar(
            context,
            submitForApproval
                ? 'Submitted ${widget.student.name} for approval.'
                : 'Saved draft for ${widget.student.name}.',
          );
        }
      }
    } catch (e) {
      if (mounted) AppUtils.showErrorSnackBar(context, 'Failed to save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final editable =
        widget.isAdmin || widget.existing == null || widget.existing!.isEditableByTeacher;
    final live = Grading.evaluate(
      assignment: _parseOpt(_assignCtrl),
      classTest: _parseOpt(_ctCtrl),
      midterm: _parseOpt(_midCtrl),
      finalExam: _parseOpt(_finalCtrl),
    );

    return Padding(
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
                  widget.student.studentId ?? '-',
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              SizedBox(
                width: 160,
                child: Text(
                  widget.student.name,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _MarkField(
                controller: _assignCtrl,
                enabled: editable && !_saving,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(width: 8),
              _MarkField(
                controller: _ctCtrl,
                enabled: editable && !_saving,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(width: 8),
              _MarkField(
                controller: _midCtrl,
                enabled: editable && !_saving,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(width: 8),
              _MarkField(
                controller: _finalCtrl,
                enabled: editable && !_saving,
                onChanged: () => setState(() {}),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 64,
                child: Text(
                  live.total.toStringAsFixed(1),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              SizedBox(
                width: 86,
                child: Text(
                  '${live.grade} (${live.gradePoint.toStringAsFixed(2)})',
                ),
              ),
              SizedBox(
                width: widget.isAdmin ? 130 : 100,
                child: widget.isAdmin
                    ? DropdownButtonFormField<String>(
                        initialValue: _adminStatus,
                        isDense: true,
                        decoration: const InputDecoration(
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                        ),
                        items: _adminStatuses
                            .map(
                              (s) => DropdownMenuItem<String>(
                                value: s,
                                child: Text(s),
                              ),
                            )
                            .toList(),
                        onChanged: _saving
                            ? null
                            : (v) {
                                if (v != null) setState(() => _adminStatus = v);
                              },
                      )
                    : Align(
                        alignment: Alignment.centerLeft,
                        child: StatusBadge(
                          status: widget.existing?.status ?? ResultStatus.draft,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: widget.isAdmin
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.tonal(
                          onPressed: _saving ? null : () => _save(),
                          child: Text(_saving ? '...' : 'Save'),
                        ),
                      )
                    : editable
                        ? Row(
                            children: [
                              OutlinedButton(
                                onPressed: _saving
                                    ? null
                                    : () => _save(submitForApproval: false),
                                child: const Text('Save'),
                              ),
                              const SizedBox(width: 6),
                              FilledButton(
                                onPressed: _saving
                                    ? null
                                    : () => _save(submitForApproval: true),
                                child: const Text('Submit'),
                              ),
                            ],
                          )
                        : const Text('Locked'),
              ),
            ],
          ),
          if (!widget.isAdmin && widget.existing?.rejectionNote != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Admin note: ${widget.existing!.rejectionNote}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
              ),
            ),
        ],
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
