import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/grading.dart';
import '../../core/theme.dart';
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
import 'attendance_pdf.dart';

class TeacherAttendanceTab extends StatefulWidget {
  const TeacherAttendanceTab({
    super.key,
    this.initialCourseId,
  });

  final String? initialCourseId;

  @override
  State<TeacherAttendanceTab> createState() => _TeacherAttendanceTabState();
}

class _TeacherAttendanceTabState extends State<TeacherAttendanceTab> {
  final _courseService = CourseService();
  final _enrollmentService = EnrollmentService();
  final _attendanceService = AttendanceService();

  final _leftVerticalCtrl = ScrollController();
  final _rightVerticalCtrl = ScrollController();
  bool _syncingScroll = false;

  String? _selectedCourseId;
  String? _selectedMonth; // null = all months, else "yyyy-MM"
  DateTime _selectedDate = DateTime.now();
  Map<String, String> _activeRecords = <String, String>{};
  String? _loadedKey;
  bool _isSaving = false;
  bool _isExporting = false;
  int _retrySeed = 0;

  static const double _rowHeight = 46;
  static const double _regWidth = 104;
  static const double _nameWidth = 136;
  static const double _dateColWidth = 64;
  static const double _pctColWidth = 68;

  String get _activeDateKey => AppUtils.formatDateKey(_selectedDate);

  @override
  void initState() {
    super.initState();
    _selectedCourseId = widget.initialCourseId;
    _leftVerticalCtrl.addListener(() {
      if (_syncingScroll || !_rightVerticalCtrl.hasClients) return;
      _syncingScroll = true;
      _rightVerticalCtrl.jumpTo(_leftVerticalCtrl.offset);
      _syncingScroll = false;
    });
    _rightVerticalCtrl.addListener(() {
      if (_syncingScroll || !_leftVerticalCtrl.hasClients) return;
      _syncingScroll = true;
      _leftVerticalCtrl.jumpTo(_rightVerticalCtrl.offset);
      _syncingScroll = false;
    });
  }

  @override
  void dispose() {
    _leftVerticalCtrl.dispose();
    _rightVerticalCtrl.dispose();
    super.dispose();
  }

  void _syncActiveRecordsFromHistory(
    String courseId,
    List<AttendanceModel> history,
  ) {
    final key = '${courseId}_$_activeDateKey';
    if (_loadedKey == key) return;
    _loadedKey = key;
    final match = history.where((h) => h.date == _activeDateKey).firstOrNull;
    _activeRecords = Map<String, String>.from(match?.records ?? {});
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

  void _cycleCell(String studentUid) {
    setState(() {
      final current = _activeRecords[studentUid];
      if (current == AttendanceStatus.present) {
        _activeRecords[studentUid] = AttendanceStatus.absent;
      } else if (current == AttendanceStatus.absent) {
        _activeRecords[studentUid] = AttendanceStatus.leave;
      } else {
        _activeRecords[studentUid] = AttendanceStatus.present;
      }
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
          s.uid: _activeRecords[s.uid] ?? AttendanceStatus.absent,
      };
      final attendance = AttendanceModel(
        id: AttendanceModel.docId(course.id, _activeDateKey),
        courseId: course.id,
        date: _activeDateKey,
        records: normalized,
        takenBy: teacherUid,
      );
      await _attendanceService.saveAttendance(attendance);
      if (mounted) {
        setState(() {
          _activeRecords = normalized;
          _loadedKey = '${course.id}_$_activeDateKey';
        });
        AppUtils.showSuccessSnackBar(
          context,
          'Attendance saved for $_activeDateKey.',
        );
      }
    } catch (e) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to save attendance: $e');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _downloadPdf(
    CourseModel course,
    List<UserModel> students,
    List<AttendanceModel> sessions,
  ) async {
    if (sessions.isEmpty) {
      AppUtils.showErrorSnackBar(context, 'No saved attendance to export.');
      return;
    }
    setState(() => _isExporting = true);
    try {
      await AttendancePdf.download(
        course: course,
        students: students,
        sessions: sessions,
      );
    } catch (e) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to download PDF: $e');
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _printPdf(
    CourseModel course,
    List<UserModel> students,
    List<AttendanceModel> sessions,
  ) async {
    if (sessions.isEmpty) {
      AppUtils.showErrorSnackBar(context, 'No saved attendance to print.');
      return;
    }
    setState(() => _isExporting = true);
    try {
      await AttendancePdf.printSheet(
        course: course,
        students: students,
        sessions: sessions,
      );
    } catch (e) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to print PDF: $e');
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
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
            message: 'Could not load your courses. Please try again.',
            error: courseSnap.error,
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
        _selectedCourseId = selectedCourse.id;

        return StreamBuilder<List<EnrollmentModel>>(
          stream:
              _enrollmentService.watchEnrollmentsForCourse(selectedCourse.id),
          builder: (context, enrollSnap) {
            if (enrollSnap.connectionState == ConnectionState.waiting) {
              return const LoadingView(message: 'Loading enrollments...');
            }
            if (enrollSnap.hasError) {
              return ErrorState(
                message: 'Could not load enrollments. Please try again.',
                error: enrollSnap.error,
                retry: () => setState(() => _retrySeed++),
              );
            }

            final enrolledIds = (enrollSnap.data ?? const <EnrollmentModel>[])
                .map((e) => e.studentId)
                .toSet();

            return StreamBuilder<List<UserModel>>(
              stream: userService.watchUsersByRole(AppRoles.student),
              builder: (context, usersSnap) {
                if (usersSnap.connectionState == ConnectionState.waiting) {
                  return const LoadingView(message: 'Loading students...');
                }
                if (usersSnap.hasError) {
                  return ErrorState(
                    message: 'Could not load students. Please try again.',
                    error: usersSnap.error,
                    retry: () => setState(() => _retrySeed++),
                  );
                }

                final students = (usersSnap.data ?? const <UserModel>[])
                    .where((u) => enrolledIds.contains(u.uid))
                    .toList()
                  ..sort(UserModel.compareByStudentId);

                return StreamBuilder<List<AttendanceModel>>(
                  stream: _attendanceService
                      .watchCourseAttendance(selectedCourse.id),
                  builder: (context, historySnap) {
                    if (historySnap.hasError) {
                      return ErrorState(
                        message: 'Could not load attendance. Please try again.',
                        error: historySnap.error,
                        retry: () => setState(() => _retrySeed++),
                      );
                    }

                    final allSessions = List<AttendanceModel>.from(
                      historySnap.data ?? const <AttendanceModel>[],
                    )..sort((a, b) => a.date.compareTo(b.date));

                    _syncActiveRecordsFromHistory(
                      selectedCourse.id,
                      allSessions,
                    );

                    final months = allSessions
                        .map(
                          (s) => s.date.length >= 7
                              ? s.date.substring(0, 7)
                              : s.date,
                        )
                        .toSet()
                        .toList()
                      ..sort((a, b) => b.compareTo(a));

                    if (_selectedMonth != null &&
                        !months.contains(_selectedMonth)) {
                      _selectedMonth = null;
                    }

                    final visibleSessions = _selectedMonth == null
                        ? allSessions
                        : allSessions
                            .where((s) => s.date.startsWith(_selectedMonth!))
                            .toList();

                    final dateKeys = <String>[
                      ...visibleSessions.map((s) => s.date),
                      if (!visibleSessions.any((s) => s.date == _activeDateKey))
                        _activeDateKey,
                    ]..sort();

                    final sessionByDate = {
                      for (final s in allSessions) s.date: s,
                    };

                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: DropdownButtonFormField<String>(
                                  initialValue: selectedCourse.id,
                                  isDense: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Course',
                                    isDense: true,
                                  ),
                                  items: courses
                                      .map(
                                        (c) => DropdownMenuItem<String>(
                                          value: c.id,
                                          child: Text(
                                            '${c.code} — ${c.name}',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    if (value != null &&
                                        value != _selectedCourseId) {
                                      setState(() {
                                        _selectedCourseId = value;
                                        _selectedMonth = null;
                                        _loadedKey = null;
                                      });
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                flex: 2,
                                child: DropdownButtonFormField<String?>(
                                  initialValue: _selectedMonth,
                                  isDense: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Month',
                                    isDense: true,
                                  ),
                                  items: [
                                    const DropdownMenuItem<String?>(
                                      value: null,
                                      child: Text('All'),
                                    ),
                                    ...months.map(
                                      (m) => DropdownMenuItem<String?>(
                                        value: m,
                                        child: Text(m),
                                      ),
                                    ),
                                  ],
                                  onChanged: (v) =>
                                      setState(() => _selectedMonth = v),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.xs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _pickDate,
                                icon: const Icon(Icons.calendar_today, size: 16),
                                label: Text(_activeDateKey),
                              ),
                              OutlinedButton.icon(
                                onPressed: students.isEmpty
                                    ? null
                                    : () {
                                        setState(() {
                                          for (final s in students) {
                                            _activeRecords[s.uid] =
                                                AttendanceStatus.present;
                                          }
                                        });
                                      },
                                icon: const Icon(Icons.done_all, size: 16),
                                label: const Text('Mark all present'),
                              ),
                              const _AttendanceLegend(),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Expanded(
                            child: students.isEmpty
                                ? const EmptyState(
                                    icon: Icons.people_outline,
                                    message:
                                        'No students enrolled in this course yet.',
                                  )
                                : _buildSpreadsheetGrid(
                                    context,
                                    students: students,
                                    dateKeys: dateKeys,
                                    sessionByDate: sessionByDate,
                                    allSessions: allSessions,
                                  ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          StickyBottomBar(
                            child: Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: (_isSaving || students.isEmpty)
                                        ? null
                                        : () => _save(
                                              selectedCourse,
                                              students,
                                              user.uid,
                                            ),
                                    icon: const Icon(
                                      Icons.save_outlined,
                                      size: 16,
                                    ),
                                    label:
                                        Text(_isSaving ? 'Saving...' : 'Save'),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                OutlinedButton.icon(
                                  onPressed: _isExporting
                                      ? null
                                      : () => _downloadPdf(
                                            selectedCourse,
                                            students,
                                            visibleSessions,
                                          ),
                                  icon: const Icon(
                                    Icons.download_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('PDF'),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                OutlinedButton.icon(
                                  onPressed: _isExporting
                                      ? null
                                      : () => _printPdf(
                                            selectedCourse,
                                            students,
                                            visibleSessions,
                                          ),
                                  icon: const Icon(
                                    Icons.print_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Print'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildSpreadsheetGrid(
    BuildContext context, {
    required List<UserModel> students,
    required List<String> dateKeys,
    required Map<String, AttendanceModel> sessionByDate,
    required List<AttendanceModel> allSessions,
  }) {
    final theme = Theme.of(context);
    final headerBg = theme.colorScheme.surfaceContainerHighest;
    final rightWidth = dateKeys.length * _dateColWidth + _pctColWidth;

    double studentPct(String uid) {
      var p = 0;
      var a = 0;
      final seenDates = <String>{};
      for (final s in allSessions) {
        seenDates.add(s.date);
        final status = s.date == _activeDateKey
            ? _activeRecords[uid]
            : s.records[uid];
        if (status == AttendanceStatus.present) p++;
        if (status == AttendanceStatus.absent) a++;
      }
      if (!seenDates.contains(_activeDateKey)) {
        final status = _activeRecords[uid];
        if (status == AttendanceStatus.present) p++;
        if (status == AttendanceStatus.absent) a++;
      }
      return Grading.attendancePercentage(present: p, absent: a);
    }

    return AppCard(
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          // Fixed left columns: Reg. No. and Name
          SizedBox(
            width: _regWidth + _nameWidth,
            child: Column(
              children: [
                Container(
                  height: _rowHeight,
                  color: headerBg,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: _regWidth - 8,
                        child: Text(
                          'Reg. No.',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: _nameWidth - 8,
                        child: Text(
                          'Name',
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    controller: _leftVerticalCtrl,
                    itemExtent: _rowHeight,
                    itemCount: students.length,
                    itemBuilder: (context, index) {
                      final s = students[index];
                      return Container(
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: theme.dividerColor.withAlpha(80),
                            ),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: _regWidth - 8,
                              child: Text(
                                s.studentId ?? '-',
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: AppTheme.tabularFigures,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: _nameWidth - 8,
                              child: Text(
                                s.name,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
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
          VerticalDivider(width: 1, color: theme.dividerColor),
          // Scrollable right columns: Dates + %
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SizedBox(
                width: rightWidth,
                child: Column(
                  children: [
                    Container(
                      height: _rowHeight,
                      color: headerBg,
                      child: Row(
                        children: [
                          ...dateKeys.map((dateKey) {
                            final isSelected = dateKey == _activeDateKey;
                            final shortDate = dateKey.length >= 10
                                ? dateKey.substring(5)
                                : dateKey;
                            return InkWell(
                              onTap: () {
                                final parsed = DateTime.tryParse(dateKey);
                                if (parsed != null) {
                                  setState(() {
                                    _selectedDate = parsed;
                                    _loadedKey = null;
                                  });
                                }
                              },
                              child: Container(
                                width: _dateColWidth,
                                alignment: Alignment.center,
                                decoration: isSelected
                                    ? BoxDecoration(
                                        color: theme.colorScheme.primary
                                            .withAlpha(30),
                                        border: Border(
                                          bottom: BorderSide(
                                            color: theme.colorScheme.primary,
                                            width: 2,
                                          ),
                                        ),
                                      )
                                    : null,
                                child: Text(
                                  shortDate,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: isSelected
                                        ? theme.colorScheme.primary
                                        : null,
                                  ),
                                ),
                              ),
                            );
                          }),
                          SizedBox(
                            width: _pctColWidth,
                            child: Center(
                              child: Text(
                                '%',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.builder(
                        controller: _rightVerticalCtrl,
                        itemExtent: _rowHeight,
                        itemCount: students.length,
                        itemBuilder: (context, index) {
                          final student = students[index];
                          final pct = studentPct(student.uid);

                          return Container(
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: theme.dividerColor.withAlpha(80),
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                ...dateKeys.map((dateKey) {
                                  final isSelected = dateKey == _activeDateKey;
                                  final status = isSelected
                                      ? _activeRecords[student.uid]
                                      : sessionByDate[dateKey]
                                          ?.records[student.uid];

                                  return SizedBox(
                                    width: _dateColWidth,
                                    child: Center(
                                      child: _AttendanceBox(
                                        status: status,
                                        editable: isSelected,
                                        onTap: isSelected
                                            ? () => _cycleCell(student.uid)
                                            : null,
                                      ),
                                    ),
                                  );
                                }),
                                SizedBox(
                                  width: _pctColWidth,
                                  child: Center(
                                    child: Text(
                                      '${pct.toStringAsFixed(0)}%',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: AppTheme.tabularFigures,
                                        color: pct >= 75
                                            ? AppColors.success
                                            : (pct >= 60
                                                ? AppColors.warning
                                                : AppColors.danger),
                                      ),
                                    ),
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
            ),
          ),
        ],
      ),
    );
  }
}

class _AttendanceLegend extends StatelessWidget {
  const _AttendanceLegend();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        );
    return Wrap(
      spacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _dot(const Color(0xFF2E7D32), 'P: Present', style),
        _dot(const Color(0xFFC62828), 'A: Absent', style),
        _dot(const Color(0xFFEF6C00), 'L: Leave', style),
      ],
    );
  }

  Widget _dot(Color color, String label, TextStyle? style) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: style),
      ],
    );
  }
}

class _AttendanceBox extends StatelessWidget {
  const _AttendanceBox({
    required this.status,
    required this.editable,
    this.onTap,
  });

  final String? status;
  final bool editable;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (label, bg, fg) = switch (status) {
      AttendanceStatus.present => (
          'P',
          const Color(0xFFE8F5E9),
          const Color(0xFF2E7D32),
        ),
      AttendanceStatus.absent => (
          'A',
          const Color(0xFFFFEBEE),
          const Color(0xFFC62828),
        ),
      AttendanceStatus.leave => (
          'L',
          const Color(0xFFFFF8E1),
          const Color(0xFFEF6C00),
        ),
      _ => (
          '-',
          AppColors.neutralGrey.withAlpha(25),
          AppColors.neutralGrey,
        ),
    };

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 32,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(6),
          border: editable
              ? Border.all(color: fg.withAlpha(140), width: 1.2)
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}
