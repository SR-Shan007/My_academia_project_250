import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/grading.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/attendance_model.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/user_model.dart';
import '../../services/attendance_service.dart';
import '../../services/course_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/user_service.dart';
import 'attendance_sheet_screen.dart';

class TeacherAttendanceTab extends StatefulWidget {
  const TeacherAttendanceTab({super.key});

  @override
  State<TeacherAttendanceTab> createState() => _TeacherAttendanceTabState();
}

class _TeacherAttendanceTabState extends State<TeacherAttendanceTab> {
  final _courseService = CourseService();
  final _enrollmentService = EnrollmentService();
  final _attendanceService = AttendanceService();

  String? _selectedCourseId;
  DateTime _selectedDate = DateTime.now();
  Map<String, String> _records = <String, String>{};
  String? _loadedKey;
  bool _isLoadingRecord = false;
  bool _isSaving = false;
  int _retrySeed = 0;

  String get _dateKey => AppUtils.formatDateKey(_selectedDate);

  Future<void> _loadRecord(String courseId, String dateKey) async {
    final key = '${courseId}_$dateKey';
    if (_loadedKey == key) return;
    _loadedKey = key;

    setState(() => _isLoadingRecord = true);
    try {
      final existing = await _attendanceService.getAttendance(
        courseId: courseId,
        dateKey: dateKey,
      );
      if (mounted && _loadedKey == key) {
        setState(() {
          _records = Map<String, String>.from(existing?.records ?? {});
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

  Future<void> _save(
    CourseModel course,
    List<UserModel> students,
    String teacherUid,
  ) async {
    setState(() => _isSaving = true);
    try {
      final normalized = <String, String>{
        for (final s in students)
          s.uid: _records[s.uid] ?? AttendanceStatus.absent,
      };
      final attendance = AttendanceModel(
        id: AttendanceModel.docId(course.id, _dateKey),
        courseId: course.id,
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

    return StreamBuilder<List<CourseModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchTeacherCourses(user.uid),
      builder: (context, courseSnap) {
        if (courseSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading courses...');
        }
        if (courseSnap.hasError) {
          return ErrorState(
            message: 'Could not load your courses.',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final courses = courseSnap.data ?? const <CourseModel>[];
        if (courses.isEmpty) {
          return const EmptyState(
            icon: Icons.fact_check_outlined,
            message: 'No courses assigned to you yet.',
          );
        }

        final selectedCourse = courses.firstWhere(
          (c) => c.id == _selectedCourseId,
          orElse: () => courses.first,
        );
        if (_selectedCourseId != selectedCourse.id) {
          _selectedCourseId = selectedCourse.id;
        }

        final expectedKey = '${selectedCourse.id}_$_dateKey';
        if (_loadedKey != expectedKey && !_isLoadingRecord) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _loadRecord(selectedCourse.id, _dateKey);
          });
        }

        return StreamBuilder<List<EnrollmentModel>>(
          stream:
              _enrollmentService.watchEnrollmentsForCourse(selectedCourse.id),
          builder: (context, enrollSnap) {
            final enrolledIds = (enrollSnap.data ?? const <EnrollmentModel>[])
                .map((e) => e.studentId)
                .toSet();

            return StreamBuilder<List<UserModel>>(
              stream: userService.watchUsersByRole(AppRoles.student),
              builder: (context, usersSnap) {
                final students = (usersSnap.data ?? const <UserModel>[])
                    .where((u) => enrolledIds.contains(u.uid))
                    .toList()
                  ..sort(UserModel.compareByStudentId);

                return StreamBuilder<List<AttendanceModel>>(
                  stream: _attendanceService
                      .watchCourseAttendance(selectedCourse.id),
                  builder: (context, historySnap) {
                    final history =
                        historySnap.data ?? const <AttendanceModel>[];

                    double studentPct(String uid) {
                      var p = 0;
                      var a = 0;
                      for (final h in history) {
                        final st = h.records[uid];
                        if (st == AttendanceStatus.present) p++;
                        if (st == AttendanceStatus.absent) a++;
                      }
                      return Grading.attendancePercentage(present: p, absent: a);
                    }

                    return ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: selectedCourse.id,
                          decoration: const InputDecoration(labelText: 'Course'),
                          items: courses
                              .map(
                                (c) => DropdownMenuItem<String>(
                                  value: c.id,
                                  child: Text('${c.code} — ${c.name}'),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value != null && value != _selectedCourseId) {
                              setState(() {
                                _selectedCourseId = value;
                                _loadedKey = null;
                              });
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pickDate,
                                icon:
                                    const Icon(Icons.calendar_today, size: 18),
                                label: Text(_dateKey),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => AttendanceSheetScreen(
                                      course: selectedCourse,
                                      students: students,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.table_chart_outlined,
                                size: 18,
                              ),
                              label: const Text('Report & PDF'),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (_isLoadingRecord)
                          const LoadingView(message: 'Loading date record...')
                        else if (students.isEmpty)
                          const EmptyState(
                            icon: Icons.people_outline,
                            message: 'No students enrolled in this course yet.',
                          )
                        else ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton.icon(
                                onPressed: () {
                                  setState(() {
                                    for (final s in students) {
                                      _records[s.uid] =
                                          AttendanceStatus.present;
                                    }
                                  });
                                },
                                icon: const Icon(Icons.done_all, size: 18),
                                label: const Text('Mark all present'),
                              ),
                            ],
                          ),
                          ...students.map((student) {
                            final current = _records[student.uid] ??
                                AttendanceStatus.absent;
                            final pct = studentPct(student.uid);

                            return Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: AppCard(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            student.name,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                        ),
                                        Text(
                                          '${pct.toStringAsFixed(0)}%',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                      ],
                                    ),
                                    if (student.studentId != null)
                                      Text(
                                        student.studentId!,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall,
                                      ),
                                    const SizedBox(height: AppSpacing.sm),
                                    SegmentedButton<String>(
                                      showSelectedIcon: false,
                                      segments: const [
                                        ButtonSegment(
                                          value: AttendanceStatus.present,
                                          label: Text('Present'),
                                        ),
                                        ButtonSegment(
                                          value: AttendanceStatus.absent,
                                          label: Text('Absent'),
                                        ),
                                        ButtonSegment(
                                          value: AttendanceStatus.leave,
                                          label: Text('Leave'),
                                        ),
                                      ],
                                      selected: {current},
                                      onSelectionChanged: (selection) {
                                        setState(() {
                                          _records[student.uid] =
                                              selection.first;
                                        });
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: AppSpacing.md),
                          PrimaryButton(
                            label: 'Save attendance',
                            icon: Icons.save_outlined,
                            isLoading: _isSaving,
                            onPressed: () =>
                                _save(selectedCourse, students, user.uid),
                          ),
                        ],
                        const SectionHeader(title: 'Saved Dates'),
                        if (history.isEmpty)
                          const EmptyState(
                            icon: Icons.history,
                            message: 'No saved attendance history yet.',
                          )
                        else
                          ...history.map(
                            (record) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: AppCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.lg,
                                  vertical: AppSpacing.md,
                                ),
                                onTap: () {
                                  final parsed = DateTime.tryParse(record.date);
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
                                      'P:${record.presentCount} A:${record.absentCount} L:${record.leaveCount}',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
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
        );
      },
    );
  }
}
