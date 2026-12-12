import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/result_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/result_service.dart';
import '../../services/user_service.dart';

class AdminResultsPage extends StatefulWidget {
  const AdminResultsPage({super.key});

  @override
  State<AdminResultsPage> createState() => _AdminResultsPageState();
}

class _AdminResultsPageState extends State<AdminResultsPage> {
  final _resultService = ResultService();
  final _courseService = CourseService();
  final _userService = UserService();
  final _enrollmentService = EnrollmentService();

  bool _entryMode = false;
  String? _courseFilter;
  String? _statusFilter;
  String? _entryCourseId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final admin = context.watch<UserModel>();

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: StreamBuilder<List<CourseModel>>(
        stream: _courseService.watchAllCourses(),
        builder: (context, courseSnap) {
          if (courseSnap.hasError) {
            return ErrorState(
              message: 'Could not load courses. Please try again.',
              error: courseSnap.error,
            );
          }
          final courses = courseSnap.data ?? const <CourseModel>[];
          final courseMap = {for (final c in courses) c.id: c};

          return StreamBuilder<List<UserModel>>(
            stream: _userService.watchUsersByRole(AppRoles.student),
            builder: (context, studentSnap) {
              if (studentSnap.hasError) {
                return ErrorState(
                  message: 'Could not load students. Please try again.',
                  error: studentSnap.error,
                );
              }
              final allStudents = studentSnap.data ?? const <UserModel>[];
              final studentMap = {for (final s in allStudents) s.uid: s};

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Results Approval & Publishing',
                        style: theme.textTheme.headlineSmall,
                      ),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment<bool>(
                            value: false,
                            label: Text('Review & Publish'),
                            icon: Icon(Icons.fact_check_outlined),
                          ),
                          ButtonSegment<bool>(
                            value: true,
                            label: Text('Enter / Edit Results'),
                            icon: Icon(Icons.edit_note_outlined),
                          ),
                        ],
                        selected: {_entryMode},
                        onSelectionChanged: (sel) =>
                            setState(() => _entryMode = sel.first),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_entryMode)
                    Expanded(
                      child: _buildAdminEntryView(
                        courses: courses,
                        courseMap: courseMap,
                        studentMap: studentMap,
                        adminUid: admin.uid,
                      ),
                    )
                  else ...[
                    _buildReviewFilters(courses),
                    const SizedBox(height: AppSpacing.md),
                    Expanded(
                      child: _buildReviewTable(
                        courseMap: courseMap,
                        studentMap: studentMap,
                        adminUid: admin.uid,
                      ),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildAdminEntryView({
    required List<CourseModel> courses,
    required Map<String, CourseModel> courseMap,
    required Map<String, UserModel> studentMap,
    required String adminUid,
  }) {
    final selectedId = (_entryCourseId != null &&
            courseMap.containsKey(_entryCourseId))
        ? _entryCourseId
        : (courses.isNotEmpty ? courses.first.id : null);
    final selectedCourse = selectedId != null ? courseMap[selectedId] : null;

    if (courses.isEmpty) {
      return const EmptyState(
        icon: Icons.menu_book_outlined,
        message: 'Create a course first to enter results.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 340,
          child: DropdownButtonFormField<String>(
            initialValue: selectedId,
            decoration: const InputDecoration(
              labelText: 'Select Course',
              isDense: true,
            ),
            items: courses
                .map(
                  (c) => DropdownMenuItem<String>(
                    value: c.id,
                    child: Text('${c.code} — ${c.name}'),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _entryCourseId = v),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (selectedCourse != null)
          Expanded(
            child: StreamBuilder<List<EnrollmentModel>>(
              stream: _enrollmentService
                  .watchEnrollmentsForCourse(selectedCourse.id),
              builder: (context, enrollSnap) {
                if (enrollSnap.connectionState == ConnectionState.waiting) {
                  return const LoadingView(
                    message: 'Loading enrolled students...',
                  );
                }
                if (enrollSnap.hasError) {
                  return ErrorState(
                    message: 'Could not load enrollments. Please try again.',
                    error: enrollSnap.error,
                  );
                }
                final enrolledIds = (enrollSnap.data ?? const [])
                    .map((e) => e.studentId)
                    .toSet();
                final enrolledStudents = enrolledIds
                    .map((id) => studentMap[id])
                    .whereType<UserModel>()
                    .toList()
                  ..sort(UserModel.compareByStudentId);

                return ResultEntryTable(
                  course: selectedCourse,
                  students: enrolledStudents,
                  actorUid: adminUid,
                  isAdmin: true,
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildReviewFilters(List<CourseModel> courses) {
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 260,
          child: DropdownButtonFormField<String?>(
            initialValue: _courseFilter,
            decoration: const InputDecoration(
              labelText: 'Filter by Course',
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('All Courses'),
              ),
              ...courses.map(
                (c) => DropdownMenuItem<String?>(
                  value: c.id,
                  child: Text('${c.code} — ${c.name}'),
                ),
              ),
            ],
            onChanged: (v) => setState(() => _courseFilter = v),
          ),
        ),
        CategoryChip(
          label: 'All',
          selected: _statusFilter == null,
          onTap: () => setState(() => _statusFilter = null),
        ),
        ...ResultStatus.all.map(
          (s) => CategoryChip(
            label: '${s[0].toUpperCase()}${s.substring(1)}',
            selected: _statusFilter == s,
            onTap: () => setState(() => _statusFilter = s),
          ),
        ),
      ],
    );
  }

  Widget _buildReviewTable({
    required Map<String, CourseModel> courseMap,
    required Map<String, UserModel> studentMap,
    required String adminUid,
  }) {
    return StreamBuilder<List<ResultModel>>(
      stream: _resultService.watchAllResults(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading results...');
        }
        if (snapshot.hasError) {
          return ErrorState(
            message: 'Could not load results. Please try again.',
            error: snapshot.error,
          );
        }
        final all = snapshot.data ?? const <ResultModel>[];
        final filtered = all.where((r) {
          if (_courseFilter != null && r.courseId != _courseFilter) {
            return false;
          }
          if (_statusFilter != null && r.status != _statusFilter) {
            return false;
          }
          return true;
        }).toList();

        if (filtered.isEmpty) {
          return const EmptyState(
            icon: Icons.grading_outlined,
            message: 'No result records match this filter.',
          );
        }

        return AppCard(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Course')),
                  DataColumn(label: Text('Student')),
                  DataColumn(label: Text('A / CT / Mid / Fin')),
                  DataColumn(label: Text('Total')),
                  DataColumn(label: Text('Grade')),
                  DataColumn(label: Text('Status')),
                  DataColumn(label: Text('Actions')),
                ],
                rows: filtered.take(AppLayout.adminTableRowLimit).map((r) {
                  final course = courseMap[r.courseId];
                  final student = studentMap[r.studentId];
                  final code = course?.code ?? r.courseId;
                  return DataRow(
                    cells: [
                      DataCell(Text(code)),
                      DataCell(
                        Text(
                          student != null
                              ? '${student.name} (${student.studentId ?? '-'})'
                              : r.studentId,
                        ),
                      ),
                      DataCell(
                        Text(
                          '${r.assignment ?? '-'} / ${r.classTest ?? '-'} / ${r.midterm ?? '-'} / ${r.finalExam ?? '-'}',
                        ),
                      ),
                      DataCell(Text('${r.total}')),
                      DataCell(
                        Text(
                          '${r.grade} (${r.gradePoint.toStringAsFixed(2)})',
                        ),
                      ),
                      DataCell(StatusBadge(status: r.status)),
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (r.status == ResultStatus.submitted)
                              TextButton(
                                onPressed: () => _updateStatus(
                                  r,
                                  ResultStatus.approved,
                                  adminUid,
                                  code,
                                ),
                                child: const Text('Approve'),
                              ),
                            if (r.status == ResultStatus.submitted ||
                                r.status == ResultStatus.approved) ...[
                              TextButton(
                                onPressed: () =>
                                    _rejectDialog(r, adminUid, code),
                                child: const Text('Reject'),
                              ),
                              FilledButton.tonal(
                                onPressed: () => _updateStatus(
                                  r,
                                  ResultStatus.published,
                                  adminUid,
                                  code,
                                ),
                                child: const Text('Publish'),
                              ),
                            ],
                            if (r.status == ResultStatus.published)
                              TextButton(
                                onPressed: () =>
                                    _confirmUnpublish(r, adminUid, code),
                                child: const Text('Unpublish'),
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
    );
  }

  Future<void> _updateStatus(
    ResultModel result,
    String newStatus,
    String adminUid,
    String courseCode, {
    String? rejectionNote,
  }) async {
    await _resultService.updateStatusAsAdmin(
      result: result,
      newStatus: newStatus,
      adminUid: adminUid,
      courseCode: courseCode,
      rejectionNote: rejectionNote,
    );
    if (mounted) {
      AppUtils.showSuccessSnackBar(context, 'Result marked as $newStatus.');
    }
  }

  Future<void> _rejectDialog(
    ResultModel result,
    String adminUid,
    String courseCode,
  ) async {
    final noteCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Result'),
        content: TextField(
          controller: noteCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Rejection note for teacher',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _updateStatus(
        result,
        ResultStatus.rejected,
        adminUid,
        courseCode,
        rejectionNote: noteCtrl.text,
      );
    }
  }

  Future<void> _confirmUnpublish(
    ResultModel result,
    String adminUid,
    String courseCode,
  ) async {
    final ok = await ConfirmDialog.show(
      context,
      title: 'Unpublish Result',
      message:
          'Hide this published result for $courseCode from the student and revert it to approved?',
      confirmLabel: 'Unpublish',
      isDestructive: true,
    );
    if (ok && mounted) {
      await _updateStatus(result, ResultStatus.approved, adminUid, courseCode);
    }
  }
}
