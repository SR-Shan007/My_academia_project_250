import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/user_service.dart';

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({
    super.key,
    required this.roleFilter,
    required this.titleSingular,
    required this.emptyMessage,
  });

  final String roleFilter;
  final String titleSingular;
  final String emptyMessage;

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  final _searchController = TextEditingController();
  final _courseService = CourseService();
  String _query = '';
  int _retrySeed = 0;

  bool get _isStudentView => widget.roleFilter == AppRoles.student;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showCreateOrEditDialog({UserModel? existing}) async {
    final isEdit = existing != null;
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final passwordCtrl = TextEditingController();
    final idCtrl = TextEditingController(
      text: _isStudentView
          ? (existing?.studentId ?? '')
          : (existing?.employeeId ?? ''),
    );
    final deptCtrl = TextEditingController(text: existing?.department ?? '');
    final extraCtrl = TextEditingController(
      text: _isStudentView
          ? (existing?.batch ?? '')
          : (existing?.designation ?? ''),
    );
    final officeCtrl = TextEditingController(text: existing?.officeRoom ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    var selectedRole = existing?.role ?? widget.roleFilter;
    var isSaving = false;

    final userService = context.read<UserService>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            isEdit
                ? 'Edit ${widget.titleSingular}'
                : 'Add ${widget.titleSingular} Account',
          ),
          content: SizedBox(
            width: 460,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Full name'),
                      validator: (v) =>
                          AppUtils.validateRequired(v, label: 'Full name'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: emailCtrl,
                      enabled: !isEdit,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        helperText: isEdit
                            ? 'Email cannot be changed from client'
                            : 'A verification link will be sent to this email',
                      ),
                      validator: isEdit ? null : AppUtils.validateEmail,
                    ),
                    if (!isEdit) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: passwordCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Temporary password (min 6 chars)',
                        ),
                        validator: (v) {
                          final req =
                              AppUtils.validateRequired(v, label: 'Password');
                          if (req != null) return req;
                          if (v!.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: idCtrl,
                            decoration: InputDecoration(
                              labelText:
                                  _isStudentView ? 'Student ID' : 'Employee ID',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: TextFormField(
                            controller: deptCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Department'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: extraCtrl,
                            decoration: InputDecoration(
                              labelText: _isStudentView
                                  ? 'Batch / Semester'
                                  : 'Designation',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: TextFormField(
                            controller: phoneCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Phone'),
                          ),
                        ),
                      ],
                    ),
                    if (!_isStudentView) ...[
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: officeCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Office Room'),
                      ),
                    ],
                    if (isEdit) ...[
                      const SizedBox(height: AppSpacing.md),
                      DropdownButtonFormField<String>(
                        initialValue: AppRoles.all.contains(selectedRole)
                            ? selectedRole
                            : widget.roleFilter,
                        decoration: const InputDecoration(labelText: 'Role'),
                        items: AppRoles.all
                            .map(
                              (r) => DropdownMenuItem<String>(
                                value: r,
                                child: Text(r),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setDialogState(() => selectedRole = val);
                          }
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  isSaving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            PrimaryButton(
              label: isEdit ? 'Update' : 'Create Account',
              isLoading: isSaving,
              expand: false,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                setDialogState(() => isSaving = true);
                try {
                  if (isEdit) {
                    await userService.updateUserProfile(
                      uid: existing.uid,
                      name: nameCtrl.text,
                      role: selectedRole,
                      studentId: _isStudentView ? idCtrl.text : existing.studentId,
                      employeeId:
                          _isStudentView ? existing.employeeId : idCtrl.text,
                      department: deptCtrl.text,
                      batch: _isStudentView ? extraCtrl.text : existing.batch,
                      designation:
                          _isStudentView ? existing.designation : extraCtrl.text,
                      phone: phoneCtrl.text,
                      officeRoom:
                          _isStudentView ? existing.officeRoom : officeCtrl.text,
                    );
                  } else {
                    await userService.createUserByAdmin(
                      name: nameCtrl.text,
                      email: emailCtrl.text,
                      password: passwordCtrl.text,
                      role: widget.roleFilter,
                      studentId: _isStudentView ? idCtrl.text : null,
                      employeeId: _isStudentView ? null : idCtrl.text,
                      department: deptCtrl.text,
                      batch: _isStudentView ? extraCtrl.text : null,
                      designation: _isStudentView ? null : extraCtrl.text,
                      phone: phoneCtrl.text,
                      officeRoom: _isStudentView ? null : officeCtrl.text,
                    );
                  }
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  if (mounted) {
                    AppUtils.showSuccessSnackBar(
                      this.context,
                      isEdit
                          ? '${widget.titleSingular} updated.'
                          : '${widget.titleSingular} account created & verification email sent.',
                    );
                  }
                } on FirebaseAuthException catch (e) {
                  if (mounted) {
                    AppUtils.showErrorSnackBar(
                      this.context,
                      e.message ?? 'Could not create account.',
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    AppUtils.showErrorSnackBar(
                      this.context,
                      'Failed to save ${widget.titleSingular.toLowerCase()}: $e',
                    );
                  }
                } finally {
                  if (dialogContext.mounted) {
                    setDialogState(() => isSaving = false);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    emailCtrl.dispose();
    passwordCtrl.dispose();
    idCtrl.dispose();
    deptCtrl.dispose();
    extraCtrl.dispose();
    officeCtrl.dispose();
    phoneCtrl.dispose();
  }

  Future<void> _deleteUser(UserModel user) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete ${widget.titleSingular}',
      message:
          'Remove ${user.name} (${user.email}) from the system? This also removes their profile and enrollments.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    try {
      await context.read<UserService>().deleteUserProfile(user.uid);
      if (mounted) {
        AppUtils.showSuccessSnackBar(
          context,
          '${widget.titleSingular} account deleted.',
        );
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Could not delete ${widget.titleSingular.toLowerCase()}.',
        );
      }
    }
  }

  Future<void> _showDetailsDialog(
    UserModel user,
    List<CourseModel> allCourses,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${widget.titleSingular} Details'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _DetailLine('Name', user.name),
                _DetailLine('Email', user.email),
                _DetailLine('Role', user.role),
                if (_isStudentView) ...[
                  _DetailLine('Student ID', user.studentId ?? '-'),
                  _DetailLine('Department', user.department ?? '-'),
                  _DetailLine('Batch / Semester', user.batch ?? '-'),
                ] else ...[
                  _DetailLine('Employee ID', user.employeeId ?? '-'),
                  _DetailLine('Designation', user.designation ?? '-'),
                  _DetailLine('Department', user.department ?? '-'),
                  _DetailLine('Office Room', user.officeRoom ?? '-'),
                ],
                _DetailLine('Phone', user.phone ?? '-'),
                _DetailLine('Joined', AppUtils.formatDate(user.createdAt)),
                const Divider(height: AppSpacing.xl),
                Text(
                  _isStudentView ? 'Enrolled Courses & Grades' : 'Assigned Courses',
                  style: Theme.of(dialogContext).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_isStudentView)
                  StreamBuilder<List<EnrollmentModel>>(
                    stream: _courseService.watchEnrollmentsForStudent(user.uid),
                    builder: (context, snap) {
                      final enrollments = snap.data ?? const <EnrollmentModel>[];
                      if (enrollments.isEmpty) {
                        return const Text('Not enrolled in any courses.');
                      }
                      final byId = {for (final c in allCourses) c.id: c};
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: enrollments.map((e) {
                          final course = byId[e.courseId];
                          final title = course != null
                              ? '${course.code} — ${course.name}'
                              : e.courseId;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              '$title • Grade: ${e.grade ?? "Pending"}',
                            ),
                          );
                        }).toList(),
                      );
                    },
                  )
                else
                  Builder(
                    builder: (context) {
                      final taught = allCourses
                          .where((c) => c.teacherId == user.uid)
                          .toList();
                      if (taught.isEmpty) {
                        return const Text('No courses assigned yet.');
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: taught
                            .map(
                              (c) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '${c.code} — ${c.name} (${c.formattedCredit} credits)',
                                ),
                              ),
                            )
                            .toList(),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _manageStudentResources(
    UserModel student,
    List<CourseModel> allCourses,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Manage Courses & Grades — ${student.name}'),
        content: SizedBox(
          width: 480,
          height: 400,
          child: allCourses.isEmpty
              ? const EmptyState(
                  icon: Icons.menu_book_outlined,
                  message: 'No courses created yet.',
                )
              : StreamBuilder<List<EnrollmentModel>>(
                  stream: _courseService.watchEnrollmentsForStudent(student.uid),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const LoadingView();
                    }
                    final byCourse = {
                      for (final e in snap.data ?? const <EnrollmentModel>[])
                        e.courseId: e,
                    };

                    return ListView.builder(
                      itemCount: allCourses.length,
                      itemBuilder: (context, index) {
                        final course = allCourses[index];
                        final enrollment = byCourse[course.id];
                        final isEnrolled = enrollment != null;

                        return ListTile(
                          leading: Checkbox(
                            value: isEnrolled,
                            onChanged: (value) async {
                              if (value == true) {
                                await _courseService.enrollStudent(
                                  courseId: course.id,
                                  studentId: student.uid,
                                );
                              } else {
                                await _courseService.unenrollStudent(
                                  courseId: course.id,
                                  studentId: student.uid,
                                );
                              }
                            },
                          ),
                          title: Text('${course.code} — ${course.name}'),
                          subtitle: Text(
                            isEnrolled
                                ? 'Grade: ${enrollment.grade ?? "Pending"}'
                                : 'Not enrolled',
                          ),
                          trailing: isEnrolled
                              ? TextButton(
                                  onPressed: () => _editStudentGrade(
                                    student,
                                    course,
                                    enrollment,
                                  ),
                                  child: const Text('Set Grade'),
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
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _editStudentGrade(
    UserModel student,
    CourseModel course,
    EnrollmentModel enrollment,
  ) async {
    final gradeCtrl = TextEditingController(text: enrollment.grade ?? '');
    final remarksCtrl = TextEditingController(text: enrollment.remarks ?? '');
    var saving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('${course.code} Grade — ${student.name}'),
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
                    courseId: course.id,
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

  Future<void> _manageTeacherCourses(
    UserModel teacher,
    List<CourseModel> allCourses,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Assigned Courses — ${teacher.name}'),
        content: SizedBox(
          width: 460,
          height: 360,
          child: allCourses.isEmpty
              ? const EmptyState(
                  icon: Icons.menu_book_outlined,
                  message: 'No courses created yet.',
                )
              : ListView.builder(
                  itemCount: allCourses.length,
                  itemBuilder: (context, index) {
                    final course = allCourses[index];
                    final assigned = course.teacherId == teacher.uid;
                    return CheckboxListTile(
                      title: Text('${course.code} — ${course.name}'),
                      subtitle: Text('${course.formattedCredit} credits'),
                      value: assigned,
                      onChanged: (value) async {
                        if (value == true) {
                          await _courseService.updateCourse(
                            CourseModel(
                              id: course.id,
                              name: course.name,
                              code: course.code,
                              credit: course.credit,
                              teacherId: teacher.uid,
                              classroomCode: course.classroomCode,
                              resultUrl: course.resultUrl,
                              materials: course.materials,
                            ),
                          );
                          if (dialogContext.mounted) {
                            Navigator.of(dialogContext).pop();
                          }
                          if (mounted) {
                            AppUtils.showSuccessSnackBar(
                              this.context,
                              'Assigned ${course.code} to ${teacher.name}.',
                            );
                          }
                        }
                      },
                    );
                  },
                ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentAdmin = context.watch<UserModel>();
    final userService = context.read<UserService>();

    return StreamBuilder<List<CourseModel>>(
      stream: _courseService.watchAllCourses(),
      builder: (context, courseSnap) {
        final allCourses = courseSnap.data ?? const <CourseModel>[];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 360,
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      labelText:
                          'Search ${widget.titleSingular.toLowerCase()}s',
                      prefixIcon: const Icon(Icons.search),
                    ),
                    onChanged: (value) =>
                        setState(() => _query = value.trim().toLowerCase()),
                  ),
                ),
                PrimaryButton(
                  label: 'Add ${widget.titleSingular}',
                  icon: Icons.person_add_outlined,
                  expand: false,
                  onPressed: () => _showCreateOrEditDialog(),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: StreamBuilder<List<UserModel>>(
                key: ValueKey(_retrySeed),
                stream: userService.watchAllUsers(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return LoadingView(
                      message:
                          'Loading ${widget.titleSingular.toLowerCase()}s...',
                    );
                  }
                  if (snapshot.hasError) {
                    return ErrorState(
                      message:
                          'Could not load ${widget.titleSingular.toLowerCase()}s.',
                      retry: () => setState(() => _retrySeed++),
                    );
                  }

                  final roleUsers = (snapshot.data ?? const <UserModel>[])
                      .where((u) => u.role == widget.roleFilter)
                      .toList();
                  final filtered = _query.isEmpty
                      ? roleUsers
                      : roleUsers.where((u) {
                          final q = _query;
                          return u.name.toLowerCase().contains(q) ||
                              u.email.toLowerCase().contains(q) ||
                              (u.studentId ?? '').toLowerCase().contains(q) ||
                              (u.employeeId ?? '').toLowerCase().contains(q) ||
                              (u.department ?? '').toLowerCase().contains(q);
                        }).toList();

                  if (filtered.isEmpty) {
                    return EmptyState(
                      icon: _isStudentView
                          ? Icons.school_outlined
                          : Icons.person_outline,
                      message: widget.emptyMessage,
                    );
                  }

                  return AppCard(
                    padding: EdgeInsets.zero,
                    child: SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: [
                            const DataColumn(label: Text('Name')),
                            const DataColumn(label: Text('Email')),
                            DataColumn(
                              label: Text(_isStudentView ? 'ID' : 'Emp ID'),
                            ),
                            const DataColumn(label: Text('Department')),
                            DataColumn(
                              label: Text(
                                _isStudentView ? 'Batch' : 'Designation',
                              ),
                            ),
                            const DataColumn(label: Text('Actions')),
                          ],
                          rows: filtered.map((user) {
                            final isSelf = user.uid == currentAdmin.uid;
                            return DataRow(
                              cells: [
                                DataCell(Text(user.name)),
                                DataCell(Text(user.email)),
                                DataCell(
                                  Text(
                                    (_isStudentView
                                            ? user.studentId
                                            : user.employeeId) ??
                                        '-',
                                  ),
                                ),
                                DataCell(Text(user.department ?? '-')),
                                DataCell(
                                  Text(
                                    (_isStudentView
                                            ? user.batch
                                            : user.designation) ??
                                        '-',
                                  ),
                                ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'View',
                                        icon: const Icon(
                                          Icons.visibility_outlined,
                                        ),
                                        onPressed: () => _showDetailsDialog(
                                          user,
                                          allCourses,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: _isStudentView
                                            ? 'Courses & Grades'
                                            : 'Assigned Courses',
                                        icon: const Icon(
                                          Icons.menu_book_outlined,
                                        ),
                                        onPressed: () => _isStudentView
                                            ? _manageStudentResources(
                                                user,
                                                allCourses,
                                              )
                                            : _manageTeacherCourses(
                                                user,
                                                allCourses,
                                              ),
                                      ),
                                      IconButton(
                                        tooltip: 'Edit',
                                        icon: const Icon(Icons.edit_outlined),
                                        onPressed: () =>
                                            _showCreateOrEditDialog(
                                          existing: user,
                                        ),
                                      ),
                                      if (!isSelf)
                                        IconButton(
                                          tooltip: 'Delete',
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                          onPressed: () => _deleteUser(user),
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
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
