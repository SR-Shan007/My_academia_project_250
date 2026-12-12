import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/grading.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/result_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/result_service.dart';
import '../../services/semester_service.dart';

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
                  message: 'Could not load your results.',
                  retry: () => setState(() => _retrySeed++),
                );
              }

              final results = resultSnap.data ?? const <ResultModel>[];
              if (results.isEmpty) {
                return const EmptyState(
                  icon: Icons.grade_outlined,
                  message: 'No published results yet.',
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
                          StatCard(
                            label: 'Cumulative GPA (CGPA)',
                            value: cgpa.toStringAsFixed(2),
                            icon: Icons.school_outlined,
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
