import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/semester_service.dart';
import '../../services/user_service.dart';

Future<void> showSemesterManagerDialog(BuildContext context) async {
  final semesterService = SemesterService();
  final admin = context.read<UserModel>();

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Manage Semesters'),
      content: SizedBox(
        width: 520,
        height: 400,
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => _openCreateSemesterDialog(ctx, admin.uid),
                icon: const Icon(Icons.add),
                label: const Text('New Semester'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: StreamBuilder<List<SemesterModel>>(
                stream: semesterService.watchAllSemesters(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingView();
                  }
                  final semesters = snapshot.data ?? const <SemesterModel>[];
                  if (semesters.isEmpty) {
                    return const EmptyState(
                      icon: Icons.calendar_today_outlined,
                      message: 'No semesters created yet.',
                    );
                  }
                  return ListView.separated(
                    itemCount: semesters.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final s = semesters[i];
                      return ListTile(
                        title: Row(
                          children: [
                            Text(s.name),
                            if (s.isActive) ...[
                              const SizedBox(width: 8),
                              const StatusBadge(
                                status: 'active',
                                label: 'Active',
                              ),
                            ],
                          ],
                        ),
                        subtitle: Text(
                          '${AppUtils.formatShortDate(s.startDate)} – ${AppUtils.formatShortDate(s.endDate)}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!s.isActive)
                              TextButton(
                                onPressed: () async {
                                  await semesterService.setActiveSemester(
                                    s.id,
                                    admin.uid,
                                  );
                                },
                                child: const Text('Set Active'),
                              ),
                            IconButton(
                              tooltip: 'Delete semester',
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () async {
                                final ok = await ConfirmDialog.show(
                                  context,
                                  title: 'Delete Semester',
                                  message: 'Delete ${s.name}?',
                                  confirmLabel: 'Delete',
                                  isDestructive: true,
                                );
                                if (ok) {
                                  await semesterService.deleteSemester(s.id);
                                }
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

Future<void> _openCreateSemesterDialog(
  BuildContext context,
  String adminUid,
) async {
  final formKey = GlobalKey<FormState>();
  final nameCtrl = TextEditingController();
  var startDate = DateTime.now();
  var endDate = DateTime.now().add(const Duration(days: 120));

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('New Semester'),
        content: SizedBox(
          width: 400,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Semester Name (e.g., Spring 2026)',
                  ),
                  validator: (v) => AppUtils.validateRequired(v, label: 'Name'),
                ),
                const SizedBox(height: AppSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Start Date'),
                  subtitle: Text(AppUtils.formatShortDate(startDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: startDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) setState(() => startDate = picked);
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('End Date'),
                  subtitle: Text(AppUtils.formatShortDate(endDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: endDate,
                      firstDate: startDate,
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) setState(() => endDate = picked);
                  },
                ),
              ],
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
              await SemesterService().createSemester(
                SemesterModel(
                  id: '',
                  name: nameCtrl.text.trim(),
                  startDate: startDate,
                  endDate: endDate,
                  isActive: false,
                ),
                adminUid,
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Create'),
          ),
        ],
      ),
    ),
  );
}

Future<void> showAdminCourseFormDialog(
  BuildContext context, {
  CourseModel? existing,
  required List<SemesterModel> semesters,
  required List<UserModel> teachers,
}) async {
  final formKey = GlobalKey<FormState>();
  final codeCtrl = TextEditingController(text: existing?.code ?? '');
  final nameCtrl = TextEditingController(text: existing?.name ?? '');
  final creditCtrl = TextEditingController(
    text: existing != null ? existing.formattedCredit : '3',
  );
  final batchCtrl = TextEditingController(text: existing?.batch ?? '');
  final deptCtrl = TextEditingController(text: existing?.department ?? '');
  final classCodeCtrl =
      TextEditingController(text: existing?.classroomCode ?? '');

  var semesterId = existing != null &&
          semesters.any((s) => s.id == existing.semesterId)
      ? existing.semesterId
      : (semesters.isNotEmpty ? semesters.first.id : '');
  var teacherId = existing != null &&
          teachers.any((t) => t.uid == existing.teacherId)
      ? existing.teacherId
      : (teachers.isNotEmpty ? teachers.first.uid : '');
  var offered = existing?.offered ?? true;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(existing == null ? 'Add Course' : 'Edit Course'),
        content: SizedBox(
          width: 460,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(labelText: 'Course Code'),
                    validator: (v) =>
                        AppUtils.validateRequired(v, label: 'Course code'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Course Name'),
                    validator: (v) =>
                        AppUtils.validateRequired(v, label: 'Course name'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: creditCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Credits'),
                    validator: (v) => AppUtils.validateNumberRange(
                      v,
                      min: 0.5,
                      max: 12,
                      label: 'Credits',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: batchCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Batch (e.g. 2023)',
                    ),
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
                  DropdownButtonFormField<String>(
                    initialValue: teacherId.isEmpty ? null : teacherId,
                    decoration: const InputDecoration(labelText: 'Teacher'),
                    items: teachers
                        .map(
                          (t) => DropdownMenuItem<String>(
                            value: t.uid,
                            child: Text('${t.name} (${t.email})'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => teacherId = v ?? ''),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: deptCtrl,
                    decoration: const InputDecoration(labelText: 'Department'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: classCodeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Google Classroom Code (optional)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Offered this semester'),
                    value: offered,
                    onChanged: (v) => setState(() => offered = v),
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
              final admin = context.read<UserModel>();
              final course = CourseModel(
                id: existing?.id ?? '',
                code: codeCtrl.text.trim(),
                name: nameCtrl.text.trim(),
                credit: double.tryParse(creditCtrl.text.trim()) ?? 3.0,
                semesterId: semesterId,
                teacherId: teacherId,
                batch: batchCtrl.text.trim(),
                classroomCode: classCodeCtrl.text.trim(),
                department: deptCtrl.text.trim(),
                offered: offered,
                createdBy: existing?.createdBy ?? admin.uid,
              );
              final service = CourseService();
              if (existing == null) {
                await service.createCourse(course, actorId: admin.uid);
              } else {
                await service.updateCourse(
                  course,
                  actorId: admin.uid,
                  previousTeacherId: existing.teacherId,
                );
              }
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(existing == null ? 'Create' : 'Save'),
          ),
        ],
      ),
    ),
  );
}

Future<void> showCourseEnrollmentsDialog(
  BuildContext context,
  CourseModel course,
) async {
  final userService = UserService();
  final enrollmentService = EnrollmentService();

  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        'Enroll Students — ${course.code}${course.batch.isNotEmpty ? ' (Batch ${course.batch})' : ''}',
      ),
      content: SizedBox(
        width: 520,
        height: 440,
        child: StreamBuilder<List<UserModel>>(
          stream: userService.watchUsersByRole(AppRoles.student),
          builder: (context, studentSnap) {
            final students = studentSnap.data ?? const <UserModel>[];
            final batchStudents = course.batch.isEmpty
                ? const <UserModel>[]
                : students
                    .where((s) => s.active && s.batch == course.batch)
                    .toList();

            return StreamBuilder<List<EnrollmentModel>>(
              stream: enrollmentService.watchEnrollmentsForCourse(course.id),
              builder: (context, enrollSnap) {
                final enrolledIds = (enrollSnap.data ?? const [])
                    .map((e) => e.studentId)
                    .toSet();

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (course.batch.isNotEmpty) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${batchStudents.length} active students in Batch ${course.batch}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: batchStudents.isEmpty
                                ? null
                                : () async {
                                    final count = await enrollmentService
                                        .enrollWholeBatch(
                                      courseId: course.id,
                                      semesterId: course.semesterId,
                                      batchStudents: batchStudents,
                                    );
                                    if (ctx.mounted) {
                                      AppUtils.showSuccessSnackBar(
                                        ctx,
                                        'Enrolled $count students from Batch ${course.batch}.',
                                      );
                                    }
                                  },
                            icon: const Icon(Icons.groups),
                            label: Text('Enroll whole batch (${course.batch})'),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                    ],
                    Expanded(
                      child: students.isEmpty
                          ? const Center(child: Text('No students available.'))
                          : ListView.builder(
                              itemCount: students.length,
                              itemBuilder: (context, i) {
                                final s = students[i];
                                final isEnrolled = enrolledIds.contains(s.uid);
                                return CheckboxListTile(
                                  value: isEnrolled,
                                  title: Text(
                                    '${s.studentId ?? '-'} • ${s.name}',
                                  ),
                                  subtitle: Text(
                                    'Batch ${s.batch ?? '-'}${s.department.isNotEmpty ? ' • ${s.department}' : ''}',
                                  ),
                                  onChanged: (checked) async {
                                    if (checked == true) {
                                      await enrollmentService.enrollStudent(
                                        courseId: course.id,
                                        studentId: s.uid,
                                        semesterId: course.semesterId,
                                      );
                                    } else {
                                      await enrollmentService.unenrollStudent(
                                        courseId: course.id,
                                        studentId: s.uid,
                                      );
                                    }
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Done'),
        ),
      ],
    ),
  );
}
