import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/overlap.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/exam_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/exam_service.dart';
import '../../services/semester_service.dart';

class AdminExamsPage extends StatefulWidget {
  const AdminExamsPage({super.key});

  @override
  State<AdminExamsPage> createState() => _AdminExamsPageState();
}

class _AdminExamsPageState extends State<AdminExamsPage> {
  final _examService = ExamService();
  final _courseService = CourseService();
  final _semesterService = SemesterService();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final admin = context.watch<UserModel>();

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: StreamBuilder<List<SemesterModel>>(
        stream: _semesterService.watchAllSemesters(),
        builder: (context, semSnap) {
          final semesters = semSnap.data ?? const <SemesterModel>[];
          return StreamBuilder<List<CourseModel>>(
            stream: _courseService.watchAllCourses(),
            builder: (context, courseSnap) {
              final courses = courseSnap.data ?? const <CourseModel>[];
              final courseMap = {for (final c in courses) c.id: c};

              return StreamBuilder<List<ExamModel>>(
                stream: _examService.watchAllExams(),
                builder: (context, examSnap) {
                  if (examSnap.connectionState == ConnectionState.waiting) {
                    return const LoadingView(message: 'Loading exams...');
                  }
                  if (examSnap.hasError) {
                    return const ErrorState(message: 'Could not load exams.');
                  }
                  final exams = examSnap.data ?? const <ExamModel>[];

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Exams', style: theme.textTheme.headlineSmall),
                          FilledButton.icon(
                            onPressed: () => _openExamDialog(
                              context,
                              courses: courses,
                              semesters: semesters,
                              existingExams: exams,
                              courseMap: courseMap,
                              actorId: admin.uid,
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text('Schedule Exam'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Expanded(
                        child: exams.isEmpty
                            ? const EmptyState(
                                icon: Icons.event_note_outlined,
                                message: 'No exams scheduled yet.',
                              )
                            : AppCard(
                                padding: EdgeInsets.zero,
                                child: SingleChildScrollView(
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: DataTable(
                                      columns: const [
                                        DataColumn(label: Text('Course')),
                                        DataColumn(label: Text('Type')),
                                        DataColumn(label: Text('Date')),
                                        DataColumn(label: Text('Time')),
                                        DataColumn(label: Text('Room')),
                                        DataColumn(label: Text('Status')),
                                        DataColumn(label: Text('Actions')),
                                      ],
                                      rows: exams
                                          .take(AppLayout.adminTableRowLimit)
                                          .map((e) {
                                        final c = courseMap[e.courseId];
                                        return DataRow(
                                          cells: [
                                            DataCell(Text(c?.code ?? e.courseId)),
                                            DataCell(Text(
                                              ExamTypes.label(e.examType),
                                            )),
                                            DataCell(Text(
                                              AppUtils.formatShortDate(e.date),
                                            )),
                                            DataCell(Text(
                                              '${e.startTime}–${e.endTime}',
                                            )),
                                            DataCell(Text(e.room)),
                                            DataCell(
                                              StatusBadge(
                                                status: e.published
                                                    ? 'published'
                                                    : 'draft',
                                              ),
                                            ),
                                            DataCell(
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  IconButton(
                                                    tooltip: e.published
                                                        ? 'Unpublish'
                                                        : 'Publish',
                                                    icon: Icon(
                                                      e.published
                                                          ? Icons.visibility_off_outlined
                                                          : Icons.publish_outlined,
                                                      size: 20,
                                                    ),
                                                    onPressed: () =>
                                                        _examService.setPublished(
                                                      exam: e,
                                                      published: !e.published,
                                                      courseCode:
                                                          c?.code ?? e.courseId,
                                                      actorId: admin.uid,
                                                    ),
                                                  ),
                                                  IconButton(
                                                    tooltip: 'Edit exam',
                                                    icon: const Icon(
                                                      Icons.edit_outlined,
                                                      size: 20,
                                                    ),
                                                    onPressed: () =>
                                                        _openExamDialog(
                                                      context,
                                                      existing: e,
                                                      courses: courses,
                                                      semesters: semesters,
                                                      existingExams: exams,
                                                      courseMap: courseMap,
                                                      actorId: admin.uid,
                                                    ),
                                                  ),
                                                  IconButton(
                                                    tooltip: 'Delete exam',
                                                    icon: const Icon(
                                                      Icons.delete_outline,
                                                      size: 20,
                                                    ),
                                                    onPressed: () => _examService
                                                        .deleteExam(e.id),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _openExamDialog(
    BuildContext context, {
    ExamModel? existing,
    required List<CourseModel> courses,
    required List<SemesterModel> semesters,
    required List<ExamModel> existingExams,
    required Map<String, CourseModel> courseMap,
    required String actorId,
  }) async {
    if (courses.isEmpty) {
      AppUtils.showErrorSnackBar(context, 'Create a course first.');
      return;
    }
    final formKey = GlobalKey<FormState>();
    var courseId = existing?.courseId ?? courses.first.id;
    var semesterId = existing?.semesterId ??
        courseMap[courseId]?.semesterId ??
        (semesters.isNotEmpty ? semesters.first.id : '');
    var examType = existing?.examType ?? ExamTypes.midterm;
    var date = existing?.date ?? DateTime.now().add(const Duration(days: 7));
    final startCtrl = TextEditingController(text: existing?.startTime ?? '10:00');
    final endCtrl = TextEditingController(text: existing?.endTime ?? '12:00');
    final roomCtrl = TextEditingController(text: existing?.room ?? '');
    var published = existing?.published ?? true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Schedule Exam' : 'Edit Exam'),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: courseId,
                      decoration: const InputDecoration(labelText: 'Course'),
                      items: courses
                          .map(
                            (c) => DropdownMenuItem<String>(
                              value: c.id,
                              child: Text('${c.code} — ${c.name}'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          courseId = v;
                          semesterId =
                              courseMap[v]?.semesterId ?? semesterId;
                        });
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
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
                      onChanged: (v) =>
                          setState(() => examType = v ?? ExamTypes.midterm),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Exam Date'),
                      subtitle: Text(AppUtils.formatShortDate(date)),
                      trailing: const Icon(Icons.calendar_today),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: date,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) setState(() => date = picked);
                      },
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: startCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Start (HH:mm)',
                            ),
                            validator: (v) => OverlapChecker.parseMinutes(
                                      v ?? '',
                                    ) ==
                                    null
                                ? 'Use HH:mm'
                                : null,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: TextFormField(
                            controller: endCtrl,
                            decoration: const InputDecoration(
                              labelText: 'End (HH:mm)',
                            ),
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
                    const SizedBox(height: AppSpacing.sm),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Publish immediately'),
                      value: published,
                      onChanged: (v) => setState(() => published = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final exam = ExamModel(
                  id: existing?.id ?? '',
                  courseId: courseId,
                  semesterId: semesterId,
                  examType: examType,
                  date: date,
                  startTime: startCtrl.text.trim(),
                  endTime: endCtrl.text.trim(),
                  room: roomCtrl.text.trim(),
                  published: published,
                  createdBy: existing?.createdBy ?? actorId,
                );

                final conflicts = OverlapChecker.detectRoomConflicts(
                  candidate: TimeSlot(
                    id: exam.id,
                    label: courseMap[courseId]?.code ?? courseId,
                    startTime: exam.startTime,
                    endTime: exam.endTime,
                    date: exam.date,
                    room: exam.room,
                  ),
                  existing: existingExams
                      .map(
                        (e) => TimeSlot(
                          id: e.id,
                          label: courseMap[e.courseId]?.code ?? e.courseId,
                          startTime: e.startTime,
                          endTime: e.endTime,
                          date: e.date,
                          room: e.room,
                        ),
                      )
                      .toList(),
                );

                if (conflicts.isNotEmpty) {
                  final ok = await ConfirmDialog.show(
                    ctx,
                    title: 'Room Conflict Detected',
                    message:
                        '${conflicts.map((c) => '• ${c.message}').join('\n')}\n\nSave anyway?',
                    confirmLabel: 'Save Anyway',
                    isDestructive: true,
                  );
                  if (!ok) return;
                }

                final code = courseMap[courseId]?.code ?? courseId;
                if (existing == null) {
                  await _examService.createExam(
                    exam,
                    courseCode: code,
                    actorId: actorId,
                  );
                } else {
                  await _examService.updateExam(
                    exam,
                    courseCode: code,
                    actorId: actorId,
                  );
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(existing == null ? 'Schedule' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
