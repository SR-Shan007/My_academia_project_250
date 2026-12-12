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
import 'attendance_pdf.dart';

class AttendanceSheetScreen extends StatefulWidget {
  const AttendanceSheetScreen({
    super.key,
    required this.course,
    this.students,
  });

  final CourseModel course;
  final List<UserModel>? students;

  @override
  State<AttendanceSheetScreen> createState() => _AttendanceSheetScreenState();
}

class _AttendanceSheetScreenState extends State<AttendanceSheetScreen> {
  final _attendanceService = AttendanceService();
  final _courseService = CourseService();
  bool _isDownloading = false;
  bool _isPrinting = false;
  int _retrySeed = 0;

  Future<void> _downloadPdf(
    List<UserModel> students,
    List<AttendanceModel> sessions,
  ) async {
    setState(() => _isDownloading = true);
    try {
      await AttendancePdf.download(
        course: widget.course,
        students: students,
        sessions: sessions,
      );
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Failed to download attendance PDF.',
        );
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  Future<void> _printSheet(
    List<UserModel> students,
    List<AttendanceModel> sessions,
  ) async {
    setState(() => _isPrinting = true);
    try {
      await AttendancePdf.printSheet(
        course: widget.course,
        students: students,
        sessions: sessions,
      );
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Failed to print attendance records.',
        );
      }
    } finally {
      if (mounted) setState(() => _isPrinting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userService = context.read<UserService>();

    return Scaffold(
      appBar: AppBar(title: Text('${widget.course.code} Spreadsheet')),
      body: SafeArea(
        child: StreamBuilder<List<AttendanceModel>>(
          key: ValueKey(_retrySeed),
          stream: _attendanceService.watchCourseAttendance(widget.course.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingView(message: 'Loading attendance sheet...');
            }
            if (snapshot.hasError) {
              return ErrorState(
                message: 'Could not load attendance records.',
                retry: () => setState(() => _retrySeed++),
              );
            }

            final sessions = List<AttendanceModel>.from(
              snapshot.data ?? const <AttendanceModel>[],
            )..sort((a, b) => a.date.compareTo(b.date));

            if (widget.students != null) {
              return _buildSheet(context, widget.students!, sessions);
            }

            return StreamBuilder<List<EnrollmentModel>>(
              stream:
                  _courseService.watchEnrollmentsForCourse(widget.course.id),
              builder: (context, enrollSnap) {
                if (enrollSnap.connectionState == ConnectionState.waiting) {
                  return const LoadingView();
                }
                if (enrollSnap.hasError) {
                  return ErrorState(
                    message: 'Could not load course enrollments.',
                    retry: () => setState(() => _retrySeed++),
                  );
                }
                final enrolledIds =
                    (enrollSnap.data ?? const <EnrollmentModel>[])
                        .map((e) => e.studentId)
                        .toSet();

                return StreamBuilder<List<UserModel>>(
                  stream: userService.watchAllUsers(),
                  builder: (context, userSnap) {
                    if (userSnap.connectionState == ConnectionState.waiting) {
                      return const LoadingView();
                    }
                    if (userSnap.hasError) {
                      return ErrorState(
                        message: 'Could not load student list.',
                        retry: () => setState(() => _retrySeed++),
                      );
                    }
                    final students = (userSnap.data ?? const <UserModel>[])
                        .where((u) => enrolledIds.contains(u.uid))
                        .toList();
                    return _buildSheet(context, students, sessions);
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildSheet(
    BuildContext context,
    List<UserModel> students,
    List<AttendanceModel> sessions,
  ) {
    if (students.isEmpty) {
      return const EmptyState(
        icon: Icons.people_outline,
        message: 'No students enrolled in this course yet.',
      );
    }

    if (sessions.isEmpty) {
      return const EmptyState(
        icon: Icons.table_chart_outlined,
        message:
            'No saved attendance records for this course yet. Mark attendance first to populate the spreadsheet.',
      );
    }

    final busy = _isDownloading || _isPrinting;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${widget.course.code} — ${widget.course.name}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                '${sessions.length} classes • ${students.length} students',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  PrimaryButton(
                    label: 'Download PDF',
                    icon: Icons.download_outlined,
                    isLoading: _isDownloading,
                    expand: false,
                    onPressed:
                        busy ? null : () => _downloadPdf(students, sessions),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        busy ? null : () => _printSheet(students, sessions),
                    icon: _isPrinting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.print_outlined),
                    label: const Text('Print'),
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                border: TableBorder.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                columns: [
                  const DataColumn(label: Text('Student')),
                  const DataColumn(label: Text('ID')),
                  ...sessions.map(
                    (s) => DataColumn(
                      label: Text(
                        s.date.length >= 10 ? s.date.substring(5) : s.date,
                      ),
                    ),
                  ),
                  const DataColumn(label: Text('Present')),
                  const DataColumn(label: Text('%')),
                ],
                rows: students.map((student) {
                  var present = 0;
                  final dateCells = sessions.map((session) {
                    final mark = session.records[student.uid];
                    if (mark == true) {
                      present++;
                      return const DataCell(Text('P'));
                    }
                    if (mark == false) {
                      return const DataCell(Text('A'));
                    }
                    return const DataCell(Text('-'));
                  }).toList();

                  final pct = sessions.isEmpty
                      ? 0
                      : ((present / sessions.length) * 100).round();

                  return DataRow(
                    cells: [
                      DataCell(Text(student.name)),
                      DataCell(Text(student.studentId ?? '-')),
                      ...dateCells,
                      DataCell(Text('$present/${sessions.length}')),
                      DataCell(Text('$pct%')),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
