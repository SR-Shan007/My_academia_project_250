import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/overlap.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/exam_model.dart';
import '../../models/routine_model.dart';
import '../../services/exam_service.dart';
import '../../services/routine_service.dart';

Future<void> showTeacherAddClassDialog(
  BuildContext context, {
  required CourseModel course,
  required String teacherUid,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _TeacherAddClassDialog(
      course: course,
      teacherUid: teacherUid,
    ),
  );
  if (saved == true && context.mounted) {
    AppUtils.showSuccessSnackBar(context, 'Class added');
  }
}

Future<void> showTeacherAddExamDialog(
  BuildContext context, {
  required CourseModel course,
  required String teacherUid,
}) async {
  final saved = await showDialog<bool>(
    context: context,
    builder: (_) => _TeacherAddExamDialog(
      course: course,
      teacherUid: teacherUid,
    ),
  );
  if (saved == true && context.mounted) {
    AppUtils.showSuccessSnackBar(context, 'Exam added');
  }
}

class _TeacherAddClassDialog extends StatefulWidget {
  const _TeacherAddClassDialog({
    required this.course,
    required this.teacherUid,
  });

  final CourseModel course;
  final String teacherUid;

  @override
  State<_TeacherAddClassDialog> createState() => _TeacherAddClassDialogState();
}

class _TeacherAddClassDialogState extends State<_TeacherAddClassDialog> {
  final _formKey = GlobalKey<FormState>();
  final _startCtrl = TextEditingController(text: '09:00');
  final _endCtrl = TextEditingController(text: '10:30');
  final _roomCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _isSaving = false;

  @override
  void dispose() {
    _startCtrl.dispose();
    _endCtrl.dispose();
    _roomCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      final service = RoutineService();
      final existing = await service.fetchPublishedRoutines();
      final candidate = RoutineModel(
        id: '',
        courseId: widget.course.id,
        teacherId: widget.course.teacherId,
        semesterId: widget.course.semesterId,
        batch: widget.course.batch,
        dayOfWeek: null,
        date: _selectedDate,
        startTime: _startCtrl.text.trim(),
        endTime: _endCtrl.text.trim(),
        room: _roomCtrl.text.trim(),
        published: true,
        createdBy: widget.teacherUid,
      );

      final conflicts = OverlapChecker.detectRoutineConflicts(
        candidate: TimeSlot(
          id: '',
          label: widget.course.code,
          startTime: candidate.startTime,
          endTime: candidate.endTime,
          date: candidate.date,
          teacherId: candidate.teacherId,
          room: candidate.room,
          batch: candidate.batch,
        ),
        existing: existing
            .map(
              (r) => TimeSlot(
                id: r.id,
                label: r.courseId,
                startTime: r.startTime,
                endTime: r.endTime,
                dayOfWeek: r.dayOfWeek,
                date: r.date,
                teacherId: r.teacherId,
                room: r.room,
                batch: r.batch,
              ),
            )
            .toList(),
      );

      if (conflicts.isNotEmpty && mounted) {
        final ok = await ConfirmDialog.show(
          context,
          title: 'Schedule Conflict Warning',
          message:
              '${conflicts.map((c) => '• ${c.message}').join('\n')}\n\nCreate anyway?',
          confirmLabel: 'Create Anyway',
          isDestructive: true,
        );
        if (!ok) {
          if (mounted) setState(() => _isSaving = false);
          return;
        }
      }

      await service.createTeacherExtraClass(
        candidate,
        courseCode: widget.course.code,
        actorId: widget.teacherUid,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        AppUtils.showErrorSnackBar(context, 'Failed to add class: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add Extra Class — ${widget.course.code}'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Class Date'),
                subtitle: Text(AppUtils.formatShortDate(_selectedDate)),
                trailing: const Icon(Icons.calendar_today),
                onTap: _isSaving
                    ? null
                    : () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _selectedDate,
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setState(() => _selectedDate = picked);
                        }
                      },
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _startCtrl,
                      enabled: !_isSaving,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Start (HH:mm)',
                        suffixIcon: IconButton(
                          tooltip: 'Pick start time',
                          icon: const Icon(Icons.schedule, size: 18),
                          onPressed: _isSaving
                              ? null
                              : () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: AppUtils.parseTimeOfDay(
                                      _startCtrl.text,
                                    ),
                                  );
                                  if (picked != null) {
                                    _startCtrl.text =
                                        AppUtils.formatTimeOfDay(picked);
                                  }
                                },
                        ),
                      ),
                      validator: (v) =>
                          OverlapChecker.parseMinutes(v ?? '') == null
                              ? 'Use HH:mm'
                              : null,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      controller: _endCtrl,
                      enabled: !_isSaving,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'End (HH:mm)',
                        suffixIcon: IconButton(
                          tooltip: 'Pick end time',
                          icon: const Icon(Icons.schedule, size: 18),
                          onPressed: _isSaving
                              ? null
                              : () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: AppUtils.parseTimeOfDay(
                                      _endCtrl.text,
                                    ),
                                  );
                                  if (picked != null) {
                                    _endCtrl.text =
                                        AppUtils.formatTimeOfDay(picked);
                                  }
                                },
                        ),
                      ),
                      validator: (v) => OverlapChecker.isValidRange(
                        _startCtrl.text,
                        v ?? '',
                      )
                          ? null
                          : 'Must be after start',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _roomCtrl,
                enabled: !_isSaving,
                decoration: const InputDecoration(labelText: 'Room'),
                validator: (v) => AppUtils.validateRequired(v, label: 'Room'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        PrimaryButton(
          label: 'Add Class',
          isLoading: _isSaving,
          expand: false,
          onPressed: _submit,
        ),
      ],
    );
  }
}

class _TeacherAddExamDialog extends StatefulWidget {
  const _TeacherAddExamDialog({
    required this.course,
    required this.teacherUid,
  });

  final CourseModel course;
  final String teacherUid;

  @override
  State<_TeacherAddExamDialog> createState() => _TeacherAddExamDialogState();
}

class _TeacherAddExamDialogState extends State<_TeacherAddExamDialog> {
  final _formKey = GlobalKey<FormState>();
  String _examType = ExamTypes.classTest;
  DateTime _examDate = DateTime.now().add(const Duration(days: 7));
  final _startCtrl = TextEditingController(text: '10:00');
  final _endCtrl = TextEditingController(text: '11:00');
  final _roomCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _startCtrl.dispose();
    _endCtrl.dispose();
    _roomCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;
    setState(() => _isSaving = true);
    try {
      final service = ExamService();
      final existing = await service.fetchPublishedExams();
      final candidate = ExamModel(
        id: '',
        courseId: widget.course.id,
        semesterId: widget.course.semesterId,
        examType: _examType,
        date: _examDate,
        startTime: _startCtrl.text.trim(),
        endTime: _endCtrl.text.trim(),
        room: _roomCtrl.text.trim(),
        published: true,
        createdBy: widget.teacherUid,
      );

      final conflicts = OverlapChecker.detectRoomConflicts(
        candidate: TimeSlot(
          id: '',
          label: '${widget.course.code} ${ExamTypes.label(_examType)}',
          startTime: candidate.startTime,
          endTime: candidate.endTime,
          date: candidate.date,
          room: candidate.room,
        ),
        existing: existing
            .map(
              (e) => TimeSlot(
                id: e.id,
                label: e.courseId,
                startTime: e.startTime,
                endTime: e.endTime,
                date: e.date,
                room: e.room,
              ),
            )
            .toList(),
      );

      if (conflicts.isNotEmpty && mounted) {
        final ok = await ConfirmDialog.show(
          context,
          title: 'Room Conflict Warning',
          message:
              '${conflicts.map((c) => '• ${c.message}').join('\n')}\n\nCreate anyway?',
          confirmLabel: 'Create Anyway',
          isDestructive: true,
        );
        if (!ok) {
          if (mounted) setState(() => _isSaving = false);
          return;
        }
      }

      await service.createExam(
        candidate,
        courseCode: widget.course.code,
        actorId: widget.teacherUid,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        AppUtils.showErrorSnackBar(context, 'Failed to add exam: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add Exam — ${widget.course.code}'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _examType,
                decoration: const InputDecoration(labelText: 'Exam Type'),
                items: ExamTypes.all
                    .map(
                      (t) => DropdownMenuItem<String>(
                        value: t,
                        child: Text(ExamTypes.label(t)),
                      ),
                    )
                    .toList(),
                onChanged: _isSaving
                    ? null
                    : (v) {
                        if (v != null) setState(() => _examType = v);
                      },
              ),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Exam Date'),
                subtitle: Text(AppUtils.formatShortDate(_examDate)),
                trailing: const Icon(Icons.calendar_today),
                onTap: _isSaving
                    ? null
                    : () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: _examDate,
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (picked != null) {
                          setState(() => _examDate = picked);
                        }
                      },
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _startCtrl,
                      enabled: !_isSaving,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'Start (HH:mm)',
                        suffixIcon: IconButton(
                          tooltip: 'Pick start time',
                          icon: const Icon(Icons.schedule, size: 18),
                          onPressed: _isSaving
                              ? null
                              : () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: AppUtils.parseTimeOfDay(
                                      _startCtrl.text,
                                    ),
                                  );
                                  if (picked != null) {
                                    _startCtrl.text =
                                        AppUtils.formatTimeOfDay(picked);
                                  }
                                },
                        ),
                      ),
                      validator: (v) =>
                          OverlapChecker.parseMinutes(v ?? '') == null
                              ? 'Use HH:mm'
                              : null,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      controller: _endCtrl,
                      enabled: !_isSaving,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                        labelText: 'End (HH:mm)',
                        suffixIcon: IconButton(
                          tooltip: 'Pick end time',
                          icon: const Icon(Icons.schedule, size: 18),
                          onPressed: _isSaving
                              ? null
                              : () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: AppUtils.parseTimeOfDay(
                                      _endCtrl.text,
                                    ),
                                  );
                                  if (picked != null) {
                                    _endCtrl.text =
                                        AppUtils.formatTimeOfDay(picked);
                                  }
                                },
                        ),
                      ),
                      validator: (v) => OverlapChecker.isValidRange(
                        _startCtrl.text,
                        v ?? '',
                      )
                          ? null
                          : 'Must be after start',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _roomCtrl,
                enabled: !_isSaving,
                decoration: const InputDecoration(labelText: 'Room'),
                validator: (v) => AppUtils.validateRequired(v, label: 'Room'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        PrimaryButton(
          label: 'Add Exam',
          isLoading: _isSaving,
          expand: false,
          onPressed: _submit,
        ),
      ],
    );
  }
}
