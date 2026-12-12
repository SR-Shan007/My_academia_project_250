import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/attendance_model.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/user_model.dart';
import '../../services/attendance_service.dart';
import '../../services/course_service.dart';
import '../../services/user_service.dart';
import 'attendance_sheet_screen.dart';

class TeacherAttendanceTab extends StatefulWidget {
  const TeacherAttendanceTab({super.key});

  @override
  State<TeacherAttendanceTab> createState() => _TeacherAttendanceTabState();
}

class _TeacherAttendanceTabState extends State<TeacherAttendanceTab> {
  final _courseService = CourseService();
  int _retrySeed = 0;

  Future<void> _showAddCourseDialog(String teacherUid) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final creditCtrl = TextEditingController(text: '3');
    final classroomCtrl = TextEditingController();
    final resultUrlCtrl = TextEditingController();
    var isSaving = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Course'),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Course name'),
                      validator: (v) =>
                          AppUtils.validateRequired(v, label: 'Course name'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: codeCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Course code'),
                            validator: (v) => AppUtils.validateRequired(
                              v,
                              label: 'Course code',
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: TextFormField(
                            controller: creditCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration:
                                const InputDecoration(labelText: 'Credit'),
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
                    TextFormField(
                      controller: classroomCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Google Classroom code (optional)',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextFormField(
                      controller: resultUrlCtrl,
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
              onPressed:
                  isSaving ? null : () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            PrimaryButton(
              label: 'Add Course',
              isLoading: isSaving,
              expand: false,
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                setDialogState(() => isSaving = true);
                try {
                  final course = CourseModel(
                    id: '',
                    name: nameCtrl.text.trim(),
                    code: codeCtrl.text.trim(),
                    credit: double.parse(creditCtrl.text.trim()),
                    teacherId: teacherUid,
                    classroomCode: classroomCtrl.text.trim(),
                    resultUrl: resultUrlCtrl.text.trim(),
                  );
                  await _courseService.createCourse(course);
                  if (dialogContext.mounted) {
                    Navigator.of(dialogContext).pop();
                  }
                  if (mounted) {
                    AppUtils.showSuccessSnackBar(
                      this.context,
                      'Course "${course.code}" added.',
                    );
                  }
                } catch (_) {
                  if (mounted) {
                    AppUtils.showErrorSnackBar(
                      this.context,
                      'Could not add course.',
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
    codeCtrl.dispose();
    creditCtrl.dispose();
    classroomCtrl.dispose();
    resultUrlCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return StreamBuilder<List<CourseModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchTeacherCourses(user.uid),
      builder: (context, courseSnap) {
        if (courseSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading attendance courses...');
        }
        if (courseSnap.hasError) {
          return ErrorState(
            message: 'Could not load your courses.',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final courses = courseSnap.data ?? const <CourseModel>[];

        return ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              'Select a course to take attendance or open its attendance spreadsheet.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (courses.isEmpty)
              const AppCard(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Text(
                    'No courses found yet. Tap "Add Course" below to add your first course.',
                  ),
                ),
              )
            else
              ...courses.map(
                (course) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${course.code} — ${course.name}',
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    '${course.formattedCredit} credits',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: AppSpacing.sm,
                          children: [
                            PrimaryButton(
                              label: 'Take Attendance',
                              icon: Icons.fact_check_outlined,
                              expand: false,
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CourseAttendanceScreen(
                                      course: course,
                                    ),
                                  ),
                                );
                              },
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => AttendanceSheetScreen(
                                      course: course,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.table_chart_outlined,
                                size: 18,
                              ),
                              label: const Text('Spreadsheet / PDF'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => _showAddCourseDialog(user.uid),
              icon: const Icon(Icons.add),
              label: const Text('Add Course'),
            ),
          ],
        );
      },
    );
  }
}

class CourseAttendanceScreen extends StatefulWidget {
  const CourseAttendanceScreen({
    super.key,
    required this.course,
  });

  final CourseModel course;

  @override
  State<CourseAttendanceScreen> createState() => _CourseAttendanceScreenState();
}

class _CourseAttendanceScreenState extends State<CourseAttendanceScreen> {
  final _courseService = CourseService();
  final _attendanceService = AttendanceService();

  DateTime _selectedDate = DateTime.now();
  Map<String, bool> _records = <String, bool>{};
  String? _loadedKey;
  bool _isLoadingRecord = false;
  bool _isSaving = false;
  int _retrySeed = 0;

  String get _dateKey => AppUtils.formatDateKey(_selectedDate);

  Future<void> _loadRecord(String dateKey) async {
    final key = '${widget.course.id}_$dateKey';
    if (_loadedKey == key) return;
    _loadedKey = key;

    setState(() => _isLoadingRecord = true);
    try {
      final existing = await _attendanceService.getAttendance(
        courseId: widget.course.id,
        dateKey: dateKey,
      );
      if (mounted && _loadedKey == key) {
        setState(() {
          _records = Map<String, bool>.from(existing?.records ?? {});
        });
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Could not load attendance for $dateKey.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingRecord = false);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked == null) return;
    setState(() {
      _selectedDate = picked;
      _loadedKey = null;
    });
  }

  Future<void> _manageStudents(List<UserModel> allStudents) async {
    await showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Manage Students — ${widget.course.code}'),
        content: SizedBox(
          width: 400,
          height: 360,
          child: allStudents.isEmpty
              ? const EmptyState(
                  icon: Icons.people_outline,
                  message: 'No student accounts exist yet.',
                )
              : StreamBuilder<List<EnrollmentModel>>(
                  stream: _courseService
                      .watchEnrollmentsForCourse(widget.course.id),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const LoadingView();
                    }
                    final enrolledIds =
                        (snapshot.data ?? const <EnrollmentModel>[])
                            .map((e) => e.studentId)
                            .toSet();

                    return ListView.builder(
                      itemCount: allStudents.length,
                      itemBuilder: (context, index) {
                        final student = allStudents[index];
                        final isEnrolled = enrolledIds.contains(student.uid);
                        return CheckboxListTile(
                          title: Text(student.name),
                          subtitle: Text(
                            student.studentId != null
                                ? '${student.studentId} • ${student.email}'
                                : student.email,
                          ),
                          value: isEnrolled,
                          onChanged: (value) async {
                            try {
                              if (value == true) {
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
                              if (context.mounted) {
                                AppUtils.showErrorSnackBar(
                                  context,
                                  'Failed to update enrollment.',
                                );
                              }
                            }
                          },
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
      ),
    );
  }

  Future<void> _save(List<UserModel> students, String teacherUid) async {
    setState(() => _isSaving = true);
    try {
      final normalized = <String, bool>{
        for (final s in students) s.uid: _records[s.uid] ?? false,
      };
      final attendance = AttendanceModel(
        id: AttendanceModel.docId(widget.course.id, _dateKey),
        courseId: widget.course.id,
        date: _dateKey,
        records: normalized,
        takenBy: teacherUid,
      );
      await _attendanceService.saveAttendance(attendance);
      if (mounted) {
        setState(() => _records = normalized);
        AppUtils.showSuccessSnackBar(
          context,
          'Attendance saved for $_dateKey.',
        );
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to save attendance.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final userService = context.read<UserService>();

    final expectedKey = '${widget.course.id}_$_dateKey';
    if (_loadedKey != expectedKey && !_isLoadingRecord) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadRecord(_dateKey);
      });
    }

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: Text('${widget.course.code} Attendance')),
        body: SafeArea(
          child: StreamBuilder<List<EnrollmentModel>>(
            key: ValueKey(_retrySeed),
            stream:
                _courseService.watchEnrollmentsForCourse(widget.course.id),
            builder: (context, enrollSnap) {
              if (enrollSnap.connectionState == ConnectionState.waiting) {
                return const LoadingView();
              }
              if (enrollSnap.hasError) {
                return ErrorState(
                  message: 'Could not load enrollments.',
                  retry: () => setState(() => _retrySeed++),
                );
              }

              final enrolledIds =
                  (enrollSnap.data ?? const <EnrollmentModel>[])
                      .map((e) => e.studentId)
                      .toSet();

              return StreamBuilder<List<UserModel>>(
                stream: userService.watchAllUsers(),
                builder: (context, usersSnap) {
                  if (usersSnap.connectionState == ConnectionState.waiting) {
                    return const LoadingView();
                  }
                  if (usersSnap.hasError) {
                    return ErrorState(
                      message: 'Could not load student list.',
                      retry: () => setState(() => _retrySeed++),
                    );
                  }

                  final allUsers = usersSnap.data ?? const <UserModel>[];
                  final allStudents =
                      allUsers.where((u) => u.isStudent).toList();
                  final enrolledStudents = allStudents
                      .where((u) => enrolledIds.contains(u.uid))
                      .toList();

                  final allPresent = enrolledStudents.isNotEmpty &&
                      enrolledStudents.every((s) => _records[s.uid] == true);

                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _pickDate,
                            icon: const Icon(Icons.calendar_today, size: 18),
                            label: Text(_dateKey),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => AttendanceSheetScreen(
                                    course: widget.course,
                                    students: enrolledStudents,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.table_chart_outlined,
                              size: 18,
                            ),
                            label: const Text('Spreadsheet / PDF'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _manageStudents(allStudents),
                            icon: const Icon(Icons.group_add_outlined, size: 18),
                            label: const Text('Students'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (_isLoadingRecord)
                        const LoadingView(message: 'Loading date record...')
                      else if (enrolledStudents.isEmpty)
                        AppCard(
                          child: Column(
                            children: [
                              const EmptyState(
                                icon: Icons.people_outline,
                                message:
                                    'No students enrolled in this course yet.',
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _manageStudents(allStudents),
                                icon: const Icon(Icons.group_add_outlined),
                                label: const Text('Enroll Students'),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              SwitchListTile(
                                title: const Text('Mark all present'),
                                value: allPresent,
                                onChanged: (value) {
                                  setState(() {
                                    for (final s in enrolledStudents) {
                                      _records[s.uid] = value;
                                    }
                                  });
                                },
                              ),
                              const Divider(height: 1),
                              ...enrolledStudents.map(
                                (student) => CheckboxListTile(
                                  title: Text(student.name),
                                  subtitle: student.studentId != null
                                      ? Text(student.studentId!)
                                      : Text(student.email),
                                  value: _records[student.uid] ?? false,
                                  onChanged: (value) {
                                    setState(() {
                                      _records[student.uid] = value ?? false;
                                    });
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PrimaryButton(
                          label: 'Save attendance',
                          icon: Icons.save_outlined,
                          isLoading: _isSaving,
                          onPressed: () => _save(enrolledStudents, user.uid),
                        ),
                      ],
                      const SectionHeader(title: 'Saved Dates'),
                      StreamBuilder<List<AttendanceModel>>(
                        stream: _attendanceService
                            .watchCourseAttendance(widget.course.id),
                        builder: (context, historySnap) {
                          final history =
                              historySnap.data ?? const <AttendanceModel>[];
                          if (history.isEmpty) {
                            return const EmptyState(
                              icon: Icons.history,
                              message: 'No saved attendance history yet.',
                            );
                          }
                          return Column(
                            children: history.map((record) {
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppSpacing.sm,
                                ),
                                child: AppCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.lg,
                                    vertical: AppSpacing.md,
                                  ),
                                  onTap: () {
                                    final parsed =
                                        DateTime.tryParse(record.date);
                                    if (parsed != null) {
                                      setState(() {
                                        _selectedDate = parsed;
                                        _loadedKey = null;
                                      });
                                    }
                                  },
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          record.date,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                      ),
                                      Text(
                                        '${record.presentCount}/${record.totalCount} present',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
