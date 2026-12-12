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
        'Add or assign a teacher account first.',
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

class ManageMaterialsDialog extends StatefulWidget {
  const ManageMaterialsDialog({
    super.key,
    required this.course,
  });

  final CourseModel course;

  static Future<void> show(
    BuildContext context, {
    required CourseModel course,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => ManageMaterialsDialog(course: course),
    );
  }

  @override
  State<ManageMaterialsDialog> createState() => _ManageMaterialsDialogState();
}

class _ManageMaterialsDialogState extends State<ManageMaterialsDialog> {
  final _courseService = CourseService();
  late final TextEditingController _classroomController;
  late final TextEditingController _resultUrlController;
  late List<CourseMaterial> _materials;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _classroomController =
        TextEditingController(text: widget.course.classroomCode);
    _resultUrlController = TextEditingController(text: widget.course.resultUrl);
    _materials = List<CourseMaterial>.from(widget.course.materials);
  }

  @override
  void dispose() {
    _classroomController.dispose();
    _resultUrlController.dispose();
    super.dispose();
  }

  Future<void> _showMaterialEditor({int? editIndex}) async {
    final existing = editIndex != null ? _materials[editIndex] : null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final urlCtrl = TextEditingController(text: existing?.url ?? '');
    final dialogFormKey = GlobalKey<FormState>();
    var selectedType = existing?.type ?? MaterialTypes.book;

    final result = await showDialog<CourseMaterial>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Add Material Link' : 'Edit Material'),
          content: SizedBox(
            width: 380,
            child: Form(
              key: dialogFormKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (v) =>
                        AppUtils.validateRequired(v, label: 'Title'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(labelText: 'Material Type'),
                    items: MaterialTypes.all
                        .map(
                          (t) => DropdownMenuItem<String>(
                            value: t,
                            child: Text(MaterialTypes.label(t)),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedType = value);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(labelText: 'Link URL'),
                    validator: (v) => AppUtils.validateUrl(v, label: 'Link URL'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!dialogFormKey.currentState!.validate()) return;
                Navigator.of(dialogContext).pop(
                  CourseMaterial(
                    title: titleCtrl.text.trim(),
                    type: selectedType,
                    url: urlCtrl.text.trim(),
                  ),
                );
              },
              child: Text(existing == null ? 'Add' : 'Update'),
            ),
          ],
        ),
      ),
    );

    titleCtrl.dispose();
    urlCtrl.dispose();

    if (result != null) {
      setState(() {
        if (editIndex != null) {
          _materials[editIndex] = result;
        } else {
          _materials.add(result);
        }
      });
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await _courseService.updateTeacherCourseDetails(
        courseId: widget.course.id,
        classroomCode: _classroomController.text,
        resultUrl: _resultUrlController.text,
        materials: _materials,
      );
      if (mounted) {
        Navigator.of(context).pop();
        AppUtils.showSuccessSnackBar(
          context,
          'Course materials & links updated.',
        );
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Could not save course materials.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Course Materials — ${widget.course.code}'),
      content: SizedBox(
        width: 500,
        height: 440,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _classroomController,
              decoration: const InputDecoration(
                labelText: 'Google Classroom code',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _resultUrlController,
              decoration: const InputDecoration(
                labelText: 'Course Result URL',
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Books, Slides & Previous Questions (${_materials.length})',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                TextButton.icon(
                  onPressed: () => _showMaterialEditor(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add Link'),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Expanded(
              child: _materials.isEmpty
                  ? const EmptyState(
                      icon: Icons.folder_open_outlined,
                      message:
                          'No books, lecture slides, or previous questions added yet.',
                    )
                  : ListView.builder(
                      itemCount: _materials.length,
                      itemBuilder: (context, index) {
                        final material = _materials[index];
                        return ListTile(
                          title: Text(material.title),
                          subtitle: Text(
                            '${MaterialTypes.label(material.type)} • ${material.url}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                onPressed: () =>
                                    _showMaterialEditor(editIndex: index),
                              ),
                              IconButton(
                                tooltip: 'Delete',
                                icon:
                                    const Icon(Icons.delete_outline, size: 20),
                                onPressed: () => setState(
                                  () => _materials.removeAt(index),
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
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        PrimaryButton(
          label: 'Save Materials',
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

  Future<void> _setGrade(
    UserModel student,
    EnrollmentModel enrollment,
  ) async {
    final gradeCtrl = TextEditingController(text: enrollment.grade ?? '');
    final remarksCtrl = TextEditingController(text: enrollment.remarks ?? '');
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Grade — ${student.name}'),
          content: SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: gradeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Grade / Result (e.g. A+, 3.75)',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: remarksCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Remarks (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  saving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            PrimaryButton(
              label: 'Save',
              isLoading: saving,
              expand: false,
              onPressed: () async {
                setDialogState(() => saving = true);
                try {
                  await _courseService.updateEnrollmentResult(
                    courseId: widget.course.id,
                    studentId: student.uid,
                    grade: gradeCtrl.text,
                    remarks: remarksCtrl.text,
                  );
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                } finally {
                  if (dialogContext.mounted) {
                    setDialogState(() => saving = false);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );

    gradeCtrl.dispose();
    remarksCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Manage Students — ${widget.course.code}'),
      content: SizedBox(
        width: 480,
        height: 400,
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

                  final byStudent = {
                    for (final e
                        in snapshot.data ?? const <EnrollmentModel>[])
                      e.studentId: e,
                  };

                  return ListView.builder(
                    itemCount: widget.students.length,
                    itemBuilder: (context, index) {
                      final student = widget.students[index];
                      final enrollment = byStudent[student.uid];
                      final isEnrolled = enrollment != null;
                      final isBusy = _busyStudentIds.contains(student.uid);

                      return ListTile(
                        leading: Checkbox(
                          value: isEnrolled,
                          onChanged: isBusy
                              ? null
                              : (value) =>
                                  _toggleEnrollment(student, value ?? false),
                        ),
                        title: Text(student.name),
                        subtitle: Text(
                          [
                            if (student.studentId != null) student.studentId!,
                            student.email,
                            if (isEnrolled && enrollment.grade != null)
                              'Grade: ${enrollment.grade}',
                          ].join(' • '),
                        ),
                        trailing: isEnrolled
                            ? TextButton(
                                onPressed: () =>
                                    _setGrade(student, enrollment),
                                child: Text(
                                  enrollment.grade != null
                                      ? 'Edit Grade'
                                      : 'Set Grade',
                                ),
                              )
                            : null,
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
