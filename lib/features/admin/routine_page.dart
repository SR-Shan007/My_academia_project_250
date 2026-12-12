import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/overlap.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/routine_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/routine_service.dart';
import '../../services/semester_service.dart';
import '../../services/user_service.dart';

class AdminRoutinePage extends StatefulWidget {
  const AdminRoutinePage({super.key});

  @override
  State<AdminRoutinePage> createState() => _AdminRoutinePageState();
}

class _AdminRoutinePageState extends State<AdminRoutinePage> {
  final _routineService = RoutineService();
  final _courseService = CourseService();
  final _semesterService = SemesterService();
  final _userService = UserService();

  String? _selectedSemesterId;
  bool _gridMode = true; // true = Weekly Grid (days as columns, time slots as rows), false = List view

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
          final semMap = {for (final s in semesters) s.id: s.name};

          return StreamBuilder<List<CourseModel>>(
            stream: _courseService.watchAllCourses(),
            builder: (context, courseSnap) {
              final courses = courseSnap.data ?? const <CourseModel>[];
              final courseMap = {for (final c in courses) c.id: c};

              return StreamBuilder<List<UserModel>>(
                stream: _userService.watchUsersByRole(AppRoles.teacher),
                builder: (context, teacherSnap) {
                  final teacherMap = {
                    for (final t in teacherSnap.data ?? const <UserModel>[])
                      t.uid: t.name,
                  };

                  return StreamBuilder<List<RoutineModel>>(
                    stream: _routineService.watchAllRoutines(),
                    builder: (context, routineSnap) {
                      if (routineSnap.connectionState ==
                          ConnectionState.waiting) {
                        return const LoadingView(message: 'Loading routine...');
                      }
                      if (routineSnap.hasError) {
                        return const ErrorState(
                          message: 'Could not load class routine.',
                        );
                      }

                      final allRoutines =
                          routineSnap.data ?? const <RoutineModel>[];
                      final filtered = _selectedSemesterId == null
                          ? allRoutines
                          : allRoutines
                              .where((r) => r.semesterId == _selectedSemesterId)
                              .toList();

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: AppSpacing.md,
                            runSpacing: AppSpacing.sm,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Class Routine',
                                style: theme.textTheme.headlineSmall,
                              ),
                              Wrap(
                                spacing: AppSpacing.sm,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 210,
                                    child: DropdownButtonFormField<String?>(
                                      initialValue: _selectedSemesterId,
                                      decoration: const InputDecoration(
                                        labelText: 'Filter Semester',
                                        isDense: true,
                                      ),
                                      items: [
                                        const DropdownMenuItem<String?>(
                                          value: null,
                                          child: Text('All Semesters'),
                                        ),
                                        ...semesters.map(
                                          (s) => DropdownMenuItem<String?>(
                                            value: s.id,
                                            child: Text(s.name),
                                          ),
                                        ),
                                      ],
                                      onChanged: (v) => setState(
                                        () => _selectedSemesterId = v,
                                      ),
                                    ),
                                  ),
                                  SegmentedButton<bool>(
                                    segments: const [
                                      ButtonSegment(
                                        value: true,
                                        icon: Icon(Icons.grid_view_outlined),
                                        label: Text('Weekly Grid'),
                                      ),
                                      ButtonSegment(
                                        value: false,
                                        icon: Icon(Icons.view_list_outlined),
                                        label: Text('List'),
                                      ),
                                    ],
                                    selected: {_gridMode},
                                    onSelectionChanged: (v) =>
                                        setState(() => _gridMode = v.first),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _selectedSemesterId == null
                                        ? null
                                        : () => _publishRoutine(
                                              semesterId: _selectedSemesterId!,
                                              semesterName:
                                                  semMap[_selectedSemesterId] ??
                                                      'Semester',
                                              routines: filtered,
                                              courseMap: courseMap,
                                              actorId: admin.uid,
                                            ),
                                    icon: const Icon(Icons.publish_outlined),
                                    label: const Text('Publish Routine'),
                                  ),
                                  FilledButton.icon(
                                    onPressed: () => _openRoutineDialog(
                                      context,
                                      courses: courses,
                                      semesters: semesters,
                                      existingRoutines: allRoutines,
                                      courseMap: courseMap,
                                      actorId: admin.uid,
                                    ),
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add Slot'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Expanded(
                            child: filtered.isEmpty
                                ? const EmptyState(
                                    icon: Icons.schedule_outlined,
                                    message: 'No routine slots scheduled yet.',
                                  )
                                : _gridMode
                                    ? _buildWeeklyGridView(
                                        filtered,
                                        allRoutines,
                                        courses,
                                        semesters,
                                        courseMap,
                                        teacherMap,
                                        admin.uid,
                                      )
                                    : _buildListView(
                                        filtered,
                                        allRoutines,
                                        courses,
                                        semesters,
                                        courseMap,
                                        teacherMap,
                                        admin.uid,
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
        },
      ),
    );
  }

  /// Weekly grid view: days of week as columns, time slots as rows.
  Widget _buildWeeklyGridView(
    List<RoutineModel> routines,
    List<RoutineModel> allRoutines,
    List<CourseModel> courses,
    List<SemesterModel> semesters,
    Map<String, CourseModel> courseMap,
    Map<String, String> teacherMap,
    String actorId,
  ) {
    final weekly = routines.where((r) => r.dayOfWeek != null).toList();
    if (weekly.isEmpty) {
      return const EmptyState(
        icon: Icons.grid_view_outlined,
        message: 'No weekly recurring slots yet. Switch to List view for one-off classes.',
      );
    }

    final timeRanges = weekly
        .map((r) => '${r.startTime}–${r.endTime}')
        .toSet()
        .toList()
      ..sort();

    final activeDays = List.generate(7, (i) => i + 1)
        .where((day) => weekly.any((r) => r.dayOfWeek == day))
        .toList();

    return AppCard(
      padding: EdgeInsets.zero,
      child: SingleChildScrollView(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            dataRowMinHeight: 64,
            dataRowMaxHeight: 120,
            columns: [
              const DataColumn(label: Text('Time Slot')),
              ...activeDays.map(
                (day) => DataColumn(label: Text(weekdayLabel(day))),
              ),
            ],
            rows: timeRanges.map((range) {
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      range,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  ...activeDays.map((day) {
                    final cellSlots = weekly
                        .where(
                          (r) =>
                              r.dayOfWeek == day &&
                              '${r.startTime}–${r.endTime}' == range,
                        )
                        .toList();
                    if (cellSlots.isEmpty) {
                      return const DataCell(Text('-'));
                    }
                    return DataCell(
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: cellSlots.map((slot) {
                          final course = courseMap[slot.courseId];
                          final teacher = teacherMap[slot.teacherId] ?? '';
                          return InkWell(
                            onTap: () => _openRoutineDialog(
                              context,
                              existing: slot,
                              courses: courses,
                              semesters: semesters,
                              existingRoutines: allRoutines,
                              courseMap: courseMap,
                              actorId: actorId,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Text(
                                '${course?.code ?? slot.courseId} • Rm ${slot.room}'
                                '${teacher.isNotEmpty ? ' • $teacher' : ''}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  }),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  /// List view showing both weekly and one-off routine slots.
  Widget _buildListView(
    List<RoutineModel> routines,
    List<RoutineModel> allRoutines,
    List<CourseModel> courses,
    List<SemesterModel> semesters,
    Map<String, CourseModel> courseMap,
    Map<String, String> teacherMap,
    String actorId,
  ) {
    final sorted = List<RoutineModel>.from(routines)
      ..sort((a, b) {
        final dayCmp = (a.dayOfWeek ?? 99).compareTo(b.dayOfWeek ?? 99);
        if (dayCmp != 0) return dayCmp;
        return a.startTime.compareTo(b.startTime);
      });

    return AppCard(
      padding: EdgeInsets.zero,
      child: ListView.separated(
        itemCount: sorted.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final slot = sorted[index];
          final course = courseMap[slot.courseId];
          final teacher = teacherMap[slot.teacherId] ?? 'Teacher';
          final dayText = slot.dayOfWeek != null
              ? weekdayLabel(slot.dayOfWeek!)
              : (slot.date != null
                  ? AppUtils.formatShortDate(slot.date!)
                  : 'TBA');

          return ListTile(
            title: Text(
              '${course?.code ?? slot.courseId} — ${course?.name ?? ''}',
            ),
            subtitle: Text(
              '$dayText • ${slot.startTime}–${slot.endTime} • Room ${slot.room} • $teacher'
              '${slot.batch.isNotEmpty ? ' • Batch ${slot.batch}' : ''}',
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StatusBadge(
                  status: slot.published ? 'published' : 'draft',
                ),
                IconButton(
                  tooltip: 'Edit slot',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => _openRoutineDialog(
                    context,
                    existing: slot,
                    courses: courses,
                    semesters: semesters,
                    existingRoutines: allRoutines,
                    courseMap: courseMap,
                    actorId: actorId,
                  ),
                ),
                IconButton(
                  tooltip: 'Delete slot',
                  icon: const Icon(Icons.delete_outline, size: 20),
                  onPressed: () => _routineService.deleteRoutine(slot.id),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<TimeSlot> _toTimeSlots(
    List<RoutineModel> routines,
    Map<String, CourseModel> courseMap,
  ) {
    return routines
        .map(
          (r) => TimeSlot(
            id: r.id,
            label: courseMap[r.courseId]?.code ?? r.courseId,
            startTime: r.startTime,
            endTime: r.endTime,
            dayOfWeek: r.dayOfWeek,
            date: r.date,
            teacherId: r.teacherId,
            room: r.room,
            batch: r.batch.isNotEmpty
                ? r.batch
                : (courseMap[r.courseId]?.batch ?? ''),
          ),
        )
        .toList();
  }

  Future<void> _publishRoutine({
    required String semesterId,
    required String semesterName,
    required List<RoutineModel> routines,
    required Map<String, CourseModel> courseMap,
    required String actorId,
  }) async {
    final slots = _toTimeSlots(routines, courseMap);
    final warnings = <String>{};
    for (final slot in slots) {
      final conflicts = OverlapChecker.detectRoutineConflicts(
        candidate: slot,
        existing: slots,
      );
      for (final c in conflicts) {
        warnings.add('${slot.label}: ${c.message}');
      }
    }

    if (warnings.isNotEmpty) {
      final proceed = await ConfirmDialog.show(
        context,
        title: 'Conflicts Detected Before Publish',
        message:
            '${warnings.take(5).join('\n')}\n\nPublish this semester routine anyway?',
        confirmLabel: 'Publish Anyway',
        isDestructive: true,
      );
      if (!proceed || !mounted) return;
    }

    final count = await _routineService.publishSemesterRoutines(
      semesterId: semesterId,
      semesterName: semesterName,
      actorId: actorId,
    );
    if (mounted) {
      AppUtils.showSuccessSnackBar(
        context,
        'Published $count routine slots for $semesterName.',
      );
    }
  }

  Future<void> _openRoutineDialog(
    BuildContext context, {
    RoutineModel? existing,
    required List<CourseModel> courses,
    required List<SemesterModel> semesters,
    required List<RoutineModel> existingRoutines,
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
    var isWeekly = existing?.date == null;
    var dayOfWeek = existing?.dayOfWeek ?? DateTime.monday;
    var oneOffDate = existing?.date ?? DateTime.now();
    final startCtrl = TextEditingController(text: existing?.startTime ?? '09:00');
    final endCtrl = TextEditingController(text: existing?.endTime ?? '10:30');
    final roomCtrl = TextEditingController(text: existing?.room ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add Routine Slot' : 'Edit Slot'),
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
                          final c = courseMap[v];
                          if (c != null && c.semesterId.isNotEmpty) {
                            semesterId = c.semesterId;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<String>(
                      initialValue: semesterId.isEmpty ? null : semesterId,
                      decoration: const InputDecoration(labelText: 'Semester'),
                      items: semesters
                          .map(
                            (s) => DropdownMenuItem<String>(
                              value: s.id,
                              child: Text(s.name),
                            ),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => semesterId = v ?? ''),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Weekly recurring class'),
                      value: isWeekly,
                      onChanged: (v) => setState(() => isWeekly = v),
                    ),
                    if (isWeekly)
                      DropdownButtonFormField<int>(
                        initialValue: dayOfWeek,
                        decoration:
                            const InputDecoration(labelText: 'Day of Week'),
                        items: List.generate(
                          7,
                          (i) => DropdownMenuItem<int>(
                            value: i + 1,
                            child: Text(weekdayLabel(i + 1)),
                          ),
                        ),
                        onChanged: (v) =>
                            setState(() => dayOfWeek = v ?? DateTime.monday),
                      )
                    else
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Class Date'),
                        subtitle: Text(AppUtils.formatShortDate(oneOffDate)),
                        trailing: const Icon(Icons.calendar_today),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: oneOffDate,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) {
                            setState(() => oneOffDate = picked);
                          }
                        },
                      ),
                    const SizedBox(height: AppSpacing.md),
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
                      validator: (v) =>
                          AppUtils.validateRequired(v, label: 'Room'),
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
                final course = courseMap[courseId];
                final candidate = RoutineModel(
                  id: existing?.id ?? '',
                  courseId: courseId,
                  teacherId: course?.teacherId ?? '',
                  semesterId: semesterId,
                  batch: course?.batch ?? '',
                  dayOfWeek: isWeekly ? dayOfWeek : null,
                  date: isWeekly ? null : oneOffDate,
                  startTime: startCtrl.text.trim(),
                  endTime: endCtrl.text.trim(),
                  room: roomCtrl.text.trim(),
                  published: existing?.published ?? false,
                  createdBy: existing?.createdBy ?? actorId,
                );

                final conflicts = OverlapChecker.detectRoutineConflicts(
                  candidate: TimeSlot(
                    id: candidate.id,
                    label: course?.code ?? courseId,
                    startTime: candidate.startTime,
                    endTime: candidate.endTime,
                    dayOfWeek: candidate.dayOfWeek,
                    date: candidate.date,
                    teacherId: candidate.teacherId,
                    room: candidate.room,
                    batch: candidate.batch,
                  ),
                  existing: _toTimeSlots(existingRoutines, courseMap),
                );

                if (conflicts.isNotEmpty) {
                  final ok = await ConfirmDialog.show(
                    ctx,
                    title: 'Schedule Conflict Detected',
                    message:
                        '${conflicts.map((c) => '• ${c.message}').join('\n')}\n\nSave anyway?',
                    confirmLabel: 'Save Anyway',
                    isDestructive: true,
                  );
                  if (!ok) return;
                }

                if (existing == null) {
                  await _routineService.createRoutine(candidate);
                } else {
                  await _routineService.updateRoutine(candidate);
                }
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: Text(existing == null ? 'Add Slot' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}
