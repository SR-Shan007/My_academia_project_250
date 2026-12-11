import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';

class CourseFormDialog extends StatefulWidget {
  const CourseFormDialog({
    super.key,
    required this.teachers,
    this.existing,
  });

  final List<UserModel> teachers;
  final CourseModel? existing;

  static Future<void> show(
    BuildContext context, {
    required List<UserModel> teachers,
    CourseModel? existing,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => CourseFormDialog(
        teachers: teachers,
        existing: existing,
      ),
    );
  }

  @override
  State<CourseFormDialog> createState() => _CourseFormDialogState();
}

class _CourseFormDialogState extends State<CourseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _courseService = CourseService();

  late final TextEditingController _nameController;
  late final TextEditingController _codeController;
  late final TextEditingController _creditController;
  late final TextEditingController _classroomController;
  late final TextEditingController _resultUrlController;
  String? _teacherId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameController = TextEditingController(text: e?.name ?? '');
    _codeController = TextEditingController(text: e?.code ?? '');
    _creditController =
        TextEditingController(text: e != null ? e.formattedCredit : '3');
    _classroomController = TextEditingController(text: e?.classroomCode ?? '');
    _resultUrlController = TextEditingController(text: e?.resultUrl ?? '');

    final teacherIds = widget.teachers.map((t) => t.uid).toSet();
    if (e != null && teacherIds.contains(e.teacherId)) {
      _teacherId = e.teacherId;
    } else if (widget.teachers.isNotEmpty) {
      _teacherId = widget.teachers.first.uid;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _codeController.dispose();
    _creditController.dispose();
    _classroomController.dispose();
    _resultUrlController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_teacherId == null) {
      AppUtils.showErrorSnackBar(
        context,
        'Assign a teacher first (promote a user to teacher in Users).',
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final course = CourseModel(
        id: widget.existing?.id ?? '',
        name: _nameController.text.trim(),
        code: _codeController.text.trim(),
        credit: double.parse(_creditController.text.trim()),
        teacherId: _teacherId!,
        classroomCode: _classroomController.text.trim(),
        resultUrl: _resultUrlController.text.trim(),
        materials: widget.existing?.materials ?? const [],
      );

      if (widget.existing == null) {
        await _courseService.createCourse(course);
      } else {
        await _courseService.updateCourse(course);
      }

      if (mounted) {
        Navigator.of(context).pop();
        AppUtils.showSuccessSnackBar(
          context,
          widget.existing == null ? 'Course created.' : 'Course updated.',
        );
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to save course.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;

    return AlertDialog(
      title: Text(isEdit ? 'Edit Course' : 'New Course'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Course name'),
                  validator: (v) =>
                      AppUtils.validateRequired(v, label: 'Course name'),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _codeController,
                        decoration:
                            const InputDecoration(labelText: 'Course code'),
                        validator: (v) =>
                            AppUtils.validateRequired(v, label: 'Course code'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextFormField(
                        controller: _creditController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Credit'),
                        validator: (v) {
                          final parsed = double.tryParse((v ?? '').trim());
                          if (parsed == null || parsed <= 0) {
                            return 'Valid credit';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<String>(
                  initialValue: _teacherId,
                  decoration: const InputDecoration(labelText: 'Teacher'),
                  items: widget.teachers
                      .map(
                        (t) => DropdownMenuItem<String>(
                          value: t.uid,
                          child: Text('${t.name} (${t.email})'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _teacherId = value),
                  validator: (v) => v == null ? 'Select a teacher' : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _classroomController,
                  decoration: const InputDecoration(
                    labelText: 'Google Classroom code (optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _resultUrlController,
                  decoration: const InputDecoration(
                    labelText: 'Result URL (optional)',
                  ),
                  validator: AppUtils.validateOptionalUrl,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        PrimaryButton(
          label: isEdit ? 'Update' : 'Create',
          isLoading: _isSaving,
          expand: false,
          onPressed: _save,
        ),
      ],
    );
  }
}

class ManageStudentsDialog extends StatefulWidget {
  const ManageStudentsDialog({
    super.key,
    required this.course,
    required this.students,
  });

  final CourseModel course;
  final List<UserModel> students;

  static Future<void> show(
    BuildContext context, {
    required CourseModel course,
    required List<UserModel> students,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => ManageStudentsDialog(
        course: course,
        students: students,
      ),
    );
  }

  @override
  State<ManageStudentsDialog> createState() => _ManageStudentsDialogState();
}

class _ManageStudentsDialogState extends State<ManageStudentsDialog> {
  final _courseService = CourseService();
  final Set<String> _busyStudentIds = <String>{};

  Future<void> _toggleEnrollment(UserModel student, bool enroll) async {
    setState(() => _busyStudentIds.add(student.uid));
    try {
      if (enroll) {
        await _courseService.enrollStudent(
          courseId: widget.course.id,
          studentId: student.uid,
        );
      } else {
        await _courseService.unenrollStudent(
          courseId: widget.course.id,
          studentId: student.uid,
        );
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Could not update enrollment for ${student.name}.',
        );
      }
    } finally {
      if (mounted) setState(() => _busyStudentIds.remove(student.uid));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Manage Students — ${widget.course.code}'),
      content: SizedBox(
        width: 440,
        height: 380,
        child: widget.students.isEmpty
            ? const EmptyState(
                icon: Icons.people_outline,
                message: 'No student accounts exist yet.',
              )
            : StreamBuilder<List<EnrollmentModel>>(
                stream:
                    _courseService.watchEnrollmentsForCourse(widget.course.id),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const LoadingView();
                  }
                  if (snapshot.hasError) {
                    return const ErrorState(
                      message: 'Could not load enrollments.',
                    );
                  }

                  final enrolledIds =
                      (snapshot.data ?? const <EnrollmentModel>[])
                          .map((e) => e.studentId)
                          .toSet();

                  return ListView.builder(
                    itemCount: widget.students.length,
                    itemBuilder: (context, index) {
                      final student = widget.students[index];
                      final isEnrolled = enrolledIds.contains(student.uid);
                      final isBusy = _busyStudentIds.contains(student.uid);

                      return CheckboxListTile(
                        title: Text(student.name),
                        subtitle: Text(
                          student.studentId != null
                              ? '${student.studentId} • ${student.email}'
                              : student.email,
                        ),
                        value: isEnrolled,
                        onChanged: isBusy
                            ? null
                            : (value) =>
                                _toggleEnrollment(student, value ?? false),
                      );
                    },
                  );
                },
              ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Done'),
        ),
      ],
    );
  }
}
