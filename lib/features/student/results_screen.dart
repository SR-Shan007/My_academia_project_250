import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/grading.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/result_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/result_service.dart';
import '../../services/semester_service.dart';

/// Shows a single course's published result (marks, total, grade) for a student.
class StudentCourseResultScreen extends StatefulWidget {
  const StudentCourseResultScreen({super.key, required this.course});

  final CourseModel course;

  @override
  State<StudentCourseResultScreen> createState() =>
      _StudentCourseResultScreenState();
}

class _StudentCourseResultScreenState extends State<StudentCourseResultScreen> {
  final _resultService = ResultService();
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: Text('${widget.course.code} Result')),
        body: SafeArea(
          child: StreamBuilder<List<ResultModel>>(
            key: ValueKey(_retrySeed),
            stream: _resultService.watchStudentPublishedResults(user.uid),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const LoadingView(message: 'Loading course result...');
              }
              if (snap.hasError) {
                return ErrorState(
                  message: 'Could not load this course result. Please try again.',
                  error: snap.error,
                  retry: () => setState(() => _retrySeed++),
                );
              }

              final result = (snap.data ?? const <ResultModel>[])
                  .where((r) => r.courseId == widget.course.id)
                  .firstOrNull;

              if (result == null) {
                return const EmptyState(
                  icon: Icons.hourglass_empty_outlined,
                  message: 'Result not published yet.',
                );
              }

              String fmtMark(double? v) =>
                  v == null ? '-' : (v == v.roundToDouble() ? '${v.toInt()}' : '$v');

              return ListView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${widget.course.code} — ${widget.course.name}',
                                style: theme.textTheme.titleMedium,
                              ),
                            ),
                            StatusBadge(
                              status: ResultStatus.published,
                              label: result.grade,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _MarkLine('Assignment (10)', fmtMark(result.assignment)),
                        _MarkLine('Class Test (20)', fmtMark(result.classTest)),
                        _MarkLine('Midterm (30)', fmtMark(result.midterm)),
                        _MarkLine('Final Exam (40)', fmtMark(result.finalExam)),
                        const Divider(height: 24),
                        _MarkLine(
                          'Total',
                          result.total.toStringAsFixed(1),
                          bold: true,
                        ),
                        _MarkLine(
                          'Grade & GP',
                          '${result.grade} (${result.gradePoint.toStringAsFixed(2)})',
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MarkLine extends StatelessWidget {
  const _MarkLine(this.label, this.value, {this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontWeight: FontWeight.w700)
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class StudentResultsScreen extends StatefulWidget {
  const StudentResultsScreen({super.key});

  @override
  State<StudentResultsScreen> createState() => _StudentResultsScreenState();
}

class _StudentResultsScreenState extends State<StudentResultsScreen> {
  final _resultService = ResultService();
  final _courseService = CourseService();
  final _semesterService = SemesterService();
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: const Text('My Results')),
        body: SafeArea(
          child: StreamBuilder<List<ResultModel>>(
            key: ValueKey(_retrySeed),
            stream: _resultService.watchStudentPublishedResults(user.uid),
            builder: (context, resultSnap) {
              if (resultSnap.connectionState == ConnectionState.waiting) {
                return const LoadingView(message: 'Loading published results...');
              }
              if (resultSnap.hasError) {
                return ErrorState(
                  message: 'Could not load your results. Please try again.',
                  error: resultSnap.error,
                  retry: () => setState(() => _retrySeed++),
                );
              }

              final results = resultSnap.data ?? const <ResultModel>[];
              if (results.isEmpty) {
                return const EmptyState(
                  icon: Icons.grade_outlined,
                  title: 'No published results yet',
                  message:
                      'Your grades will appear here once your teachers submit and the admin publishes them.',
                );
              }

              return StreamBuilder<List<CourseModel>>(
                stream: _courseService.watchAllCourses(),
                builder: (context, courseSnap) {
                  final coursesById = {
                    for (final c in courseSnap.data ?? const <CourseModel>[])
                      c.id: c,
                  };

                  return StreamBuilder<List<SemesterModel>>(
                    stream: _semesterService.watchAllSemesters(),
                    builder: (context, semSnap) {
                      final semestersById = {
                        for (final s
                            in semSnap.data ?? const <SemesterModel>[])
                          s.id: s,
                      };

                      final allGpaEntries = results.map((r) {
                        final credit = coursesById[r.courseId]?.credit ?? 0;
                        return GpaEntry(
                          gradePoint: r.gradePoint,
                          credit: credit,
                        );
                      }).toList();
                      final cgpa = Grading.computeGpa(allGpaEntries);

                      final grouped = <String, List<ResultModel>>{};
                      for (final r in results) {
                        grouped.putIfAbsent(r.semesterId, () => []).add(r);
                      }

                      return ListView(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  label: 'CGPA',
                                  value: cgpa.toStringAsFixed(2),
                                  icon: Icons.school_outlined,
                                  color: AppColors.seed,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: StatCard(
                                  label: 'Courses',
                                  value: '${results.length}',
                                  icon: Icons.menu_book_outlined,
                                  color: AppColors.info,
                                ),
                              ),
                            ],
                          ),
                          ...grouped.entries.map((entry) {
                            final semName =
                                semestersById[entry.key]?.name ?? 'Semester';
                            final semEntries = entry.value.map((r) {
                              final credit =
                                  coursesById[r.courseId]?.credit ?? 0;
                              return GpaEntry(
                                gradePoint: r.gradePoint,
                                credit: credit,
                              );
                            }).toList();
                            final semGpa = Grading.computeGpa(semEntries);

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SectionHeader(
                                  title: semName,
                                  trailing: Chip(
                                    label: Text(
                                      'GPA: ${semGpa.toStringAsFixed(2)}',
                                    ),
                                  ),
                                ),
                                ...entry.value.map((r) {
                                  final course = coursesById[r.courseId];
                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: AppSpacing.sm,
                                    ),
                                    child: AppCard(
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  course != null
                                                      ? '${course.code} — ${course.name}'
                                                      : r.courseId,
                                                  style: theme
                                                      .textTheme.titleMedium,
                                                ),
                                                const SizedBox(
                                                  height: AppSpacing.xs,
                                                ),
                                                Text(
                                                  'Total: ${r.total.toStringAsFixed(1)} • '
                                                  'GP: ${r.gradePoint.toStringAsFixed(2)}'
                                                  '${course != null ? ' • ${course.formattedCredit} cr' : ''}',
                                                  style: theme
                                                      .textTheme.bodySmall,
                                                ),
                                              ],
                                            ),
                                          ),
                                          StatusBadge(
                                            status: ResultStatus.published,
                                            label: r.grade,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }),
                              ],
                            );
                          }),
                        ],
                      );
                    },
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
