import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/grading.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/attendance_model.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';
import '../../services/attendance_service.dart';
import 'attendance_pdf.dart';

class AttendanceSheetScreen extends StatefulWidget {
  const AttendanceSheetScreen({
    super.key,
    required this.course,
    required this.students,
  });

  final CourseModel course;
  final List<UserModel> students;

  @override
  State<AttendanceSheetScreen> createState() => _AttendanceSheetScreenState();
}

class _AttendanceSheetScreenState extends State<AttendanceSheetScreen> {
  final _attendanceService = AttendanceService();
  bool _isExporting = false;
  int _retrySeed = 0;

  Future<void> _downloadPdf(List<AttendanceModel> sessions) async {
    setState(() => _isExporting = true);
    try {
      await AttendancePdf.download(
        course: widget.course,
        students: widget.students,
        sessions: sessions,
      );
    } catch (e) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Failed to download attendance PDF: $e',
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _printPdf(List<AttendanceModel> sessions) async {
    setState(() => _isExporting = true);
    try {
      await AttendancePdf.printSheet(
        course: widget.course,
        students: widget.students,
        sessions: sessions,
      );
    } catch (e) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Failed to print attendance PDF: $e',
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.course.code} Attendance Report')),
      body: SafeArea(
        child: StreamBuilder<List<AttendanceModel>>(
          key: ValueKey(_retrySeed),
          stream: _attendanceService.watchCourseAttendance(widget.course.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingView(message: 'Loading attendance report...');
            }
            if (snapshot.hasError) {
              return ErrorState(
                message: 'Could not load attendance records. Please try again.',
                error: snapshot.error,
                retry: () => setState(() => _retrySeed++),
              );
            }

            final sessions = List<AttendanceModel>.from(
              snapshot.data ?? const <AttendanceModel>[],
            )..sort((a, b) => a.date.compareTo(b.date));

            if (sessions.isEmpty) {
              return const EmptyState(
                icon: Icons.table_chart_outlined,
                message: 'No saved attendance dates for this course yet.',
              );
            }

            final sortedStudents = List<UserModel>.from(widget.students)
              ..sort(UserModel.compareByStudentId);

            if (sortedStudents.isEmpty) {
              return const EmptyState(
                icon: Icons.people_outline,
                message: 'No students enrolled in this course.',
              );
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${sessions.length} classes • ${sortedStudents.length} students (Leave excluded from %)',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton.icon(
                            onPressed: _isExporting
                                ? null
                                : () => _downloadPdf(sessions),
                            icon: const Icon(Icons.download_outlined, size: 18),
                            label: const Text('Download PDF'),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          FilledButton.icon(
                            onPressed:
                                _isExporting ? null : () => _printPdf(sessions),
                            icon: const Icon(Icons.print_outlined, size: 18),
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
                        columns: [
                          const DataColumn(label: Text('Reg. No.')),
                          const DataColumn(label: Text('Name')),
                          ...sessions.map(
                            (s) => DataColumn(
                              label: Text(
                                s.date.length >= 10
                                    ? s.date.substring(5)
                                    : s.date,
                              ),
                            ),
                          ),
                          const DataColumn(label: Text('%')),
                        ],
                        rows: sortedStudents.map((student) {
                          var present = 0;
                          var absent = 0;
                          final dateCells = sessions.map((session) {
                            final status = session.records[student.uid];
                            if (status == AttendanceStatus.present) {
                              present++;
                              return const DataCell(Text('P'));
                            }
                            if (status == AttendanceStatus.absent) {
                              absent++;
                              return const DataCell(Text('A'));
                            }
                            if (status == AttendanceStatus.leave) {
                              return const DataCell(Text('L'));
                            }
                            return const DataCell(Text('-'));
                          }).toList();

                          final pct = Grading.attendancePercentage(
                            present: present,
                            absent: absent,
                          );

                          return DataRow(
                            cells: [
                              DataCell(Text(student.studentId ?? '-')),
                              DataCell(Text(student.name)),
                              ...dateCells,
                              DataCell(Text('${pct.toStringAsFixed(1)}%')),
                            ],
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
