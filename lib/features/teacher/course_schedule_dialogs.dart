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
  final formKey = GlobalKey<FormState>();
  final startCtrl = TextEditingController(text: '09:00');
  final endCtrl = TextEditingController(text: '10:30');
  final roomCtrl = TextEditingController();
  var selectedDate = DateTime.now();
  var isSaving = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text('Add Extra Class — ${course.code}'),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Class Date'),
                  subtitle: Text(AppUtils.formatShortDate(selectedDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => selectedDate = picked);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: startCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Start (HH:mm)'),
                        validator: (v) =>
                            OverlapChecker.parseMinutes(v ?? '') == null
                                ? 'Use HH:mm'
                                : null,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: endCtrl,
                        decoration:
                            const InputDecoration(labelText: 'End (HH:mm)'),
                        validator: (v) => OverlapChecker.isValidRange(
                          startCtrl.text,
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
                  controller: roomCtrl,
                  decoration: const InputDecoration(labelText: 'Room'),
                  validator: (v) => AppUtils.validateRequired(v, label: 'Room'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          PrimaryButton(
            label: 'Add Class',
            isLoading: isSaving,
            expand: false,
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              setState(() => isSaving = true);
              try {
                final service = RoutineService();
                final existing = await service.watchPublishedRoutines().first;
                final candidate = RoutineModel(
                  id: '',
                  courseId: course.id,
                  teacherId: course.teacherId,
                  semesterId: course.semesterId,
                  batch: course.batch,
                  dayOfWeek: null,
                  date: selectedDate,
                  startTime: startCtrl.text.trim(),
                  endTime: endCtrl.text.trim(),
                  room: roomCtrl.text.trim(),
                  published: true,
                  createdBy: teacherUid,
                );

                final conflicts = OverlapChecker.detectRoutineConflicts(
                  candidate: TimeSlot(
                    id: '',
                    label: course.code,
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

                if (conflicts.isNotEmpty && ctx.mounted) {
                  final ok = await ConfirmDialog.show(
                    ctx,
                    title: 'Schedule Conflict Warning',
                    message:
                        '${conflicts.map((c) => '• ${c.message}').join('\n')}\n\nCreate anyway?',
                    confirmLabel: 'Create Anyway',
                    isDestructive: true,
                  );
                  if (!ok) {
                    if (ctx.mounted) setState(() => isSaving = false);
                    return;
                  }
                }

                await service.createTeacherExtraClass(
                  candidate,
                  courseCode: course.code,
                  actorId: teacherUid,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (context.mounted) {
                  AppUtils.showSuccessSnackBar(
                    context,
                    'Extra class added and students notified.',
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  AppUtils.showErrorSnackBar(
                    context,
                    'Failed to add class: $e',
                  );
                }
              } finally {
                if (ctx.mounted) setState(() => isSaving = false);
              }
            },
          ),
        ],
      ),
    ),
  );

  startCtrl.dispose();
  endCtrl.dispose();
  roomCtrl.dispose();
}

Future<void> showTeacherAddExamDialog(
  BuildContext context, {
  required CourseModel course,
  required String teacherUid,
}) async {
  final formKey = GlobalKey<FormState>();
  var examType = ExamTypes.classTest;
  var examDate = DateTime.now().add(const Duration(days: 7));
  final startCtrl = TextEditingController(text: '10:00');
  final endCtrl = TextEditingController(text: '11:00');
  final roomCtrl = TextEditingController();
  var isSaving = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text('Add Exam — ${course.code}'),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: examType,
                  decoration: const InputDecoration(labelText: 'Exam Type'),
                  items: ExamTypes.all
                      .map(
                        (t) => DropdownMenuItem<String>(
                          value: t,
                          child: Text(ExamTypes.label(t)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => examType = v);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Exam Date'),
                  subtitle: Text(AppUtils.formatShortDate(examDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: examDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => examDate = picked);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: startCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Start (HH:mm)'),
                        validator: (v) =>
                            OverlapChecker.parseMinutes(v ?? '') == null
                                ? 'Use HH:mm'
                                : null,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: endCtrl,
                        decoration:
                            const InputDecoration(labelText: 'End (HH:mm)'),
                        validator: (v) => OverlapChecker.isValidRange(
                          startCtrl.text,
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
                  controller: roomCtrl,
                  decoration: const InputDecoration(labelText: 'Room'),
                  validator: (v) => AppUtils.validateRequired(v, label: 'Room'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          PrimaryButton(
            label: 'Add Exam',
            isLoading: isSaving,
            expand: false,
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              setState(() => isSaving = true);
              try {
                final service = ExamService();
                final existing = await service.watchPublishedExams().first;
                final candidate = ExamModel(
                  id: '',
                  courseId: course.id,
                  semesterId: course.semesterId,
                  examType: examType,
                  date: examDate,
                  startTime: startCtrl.text.trim(),
                  endTime: endCtrl.text.trim(),
                  room: roomCtrl.text.trim(),
                  published: true,
                  createdBy: teacherUid,
                );

                final conflicts = OverlapChecker.detectRoomConflicts(
                  candidate: TimeSlot(
                    id: '',
                    label: '${course.code} ${ExamTypes.label(examType)}',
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

                if (conflicts.isNotEmpty && ctx.mounted) {
                  final ok = await ConfirmDialog.show(
                    ctx,
                    title: 'Room Conflict Warning',
                    message:
                        '${conflicts.map((c) => '• ${c.message}').join('\n')}\n\nCreate anyway?',
                    confirmLabel: 'Create Anyway',
                    isDestructive: true,
                  );
                  if (!ok) {
                    if (ctx.mounted) setState(() => isSaving = false);
                    return;
                  }
                }

                await service.createExam(
                  candidate,
                  courseCode: course.code,
                  actorId: teacherUid,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
                if (context.mounted) {
                  AppUtils.showSuccessSnackBar(
                    context,
                    'Exam added and students notified.',
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  AppUtils.showErrorSnackBar(
                    context,
                    'Failed to add exam: $e',
                  );
                }
              } finally {
                if (ctx.mounted) setState(() => isSaving = false);
              }
            },
          ),
        ],
      ),
    ),
  );

  startCtrl.dispose();
  endCtrl.dispose();
  roomCtrl.dispose();
}
