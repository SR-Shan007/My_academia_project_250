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
  final _attendanceService = AttendanceService();

  String? _selectedCourseId;
  DateTime _selectedDate = DateTime.now();
  Map<String, bool> _records = <String, bool>{};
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

  Future<void> _save(
    CourseModel course,
    List<UserModel> students,
    String teacherUid,
  ) async {
    setState(() => _isSaving = true);
    try {
      final normalized = <String, bool>{
        for (final s in students) s.uid: _records[s.uid] ?? false,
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
          stream: _courseService.watchEnrollmentsForCourse(selectedCourse.id),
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

            final enrolledIds = (enrollSnap.data ?? const <EnrollmentModel>[])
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

                final students = (usersSnap.data ?? const <UserModel>[])
                    .where((u) => enrolledIds.contains(u.uid))
                    .toList();

                final allPresent = students.isNotEmpty &&
                    students.every((s) => _records[s.uid] == true);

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
                            icon: const Icon(Icons.calendar_today, size: 18),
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
                          icon: const Icon(Icons.table_chart_outlined, size: 18),
                          label: const Text('Sheet & PDF'),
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
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text('Mark all present'),
                              value: allPresent,
                              onChanged: (value) {
                                setState(() {
                                  for (final s in students) {
                                    _records[s.uid] = value;
                                  }
                                });
                              },
                            ),
                            const Divider(height: 1),
                            ...students.map(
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
                        onPressed: () => _save(
                          selectedCourse,
                          students,
                          user.uid,
                        ),
                      ),
                    ],
                    const SectionHeader(title: 'Saved Dates'),
                    StreamBuilder<List<AttendanceModel>>(
                      stream: _attendanceService
                          .watchCourseAttendance(selectedCourse.id),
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
        );
      },
    );
  }
}
