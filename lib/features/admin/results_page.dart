import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/result_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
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

  String? _courseFilter;
  String? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final admin = context.watch<UserModel>();

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: StreamBuilder<List<CourseModel>>(
        stream: _courseService.watchAllCourses(),
        builder: (context, courseSnap) {
          final courses = courseSnap.data ?? const <CourseModel>[];
          final courseMap = {for (final c in courses) c.id: c};

          return StreamBuilder<List<UserModel>>(
            stream: _userService.watchUsersByRole(AppRoles.student),
            builder: (context, studentSnap) {
              final studentMap = {
                for (final s in studentSnap.data ?? const <UserModel>[])
                  s.uid: s,
              };

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Results Approval & Publishing',
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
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
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(
                    child: StreamBuilder<List<ResultModel>>(
                      stream: _resultService.watchAllResults(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const LoadingView(
                            message: 'Loading results...',
                          );
                        }
                        if (snapshot.hasError) {
                          return const ErrorState(
                            message: 'Could not load results.',
                          );
                        }
                        final all = snapshot.data ?? const <ResultModel>[];
                        final filtered = all.where((r) {
                          if (_courseFilter != null &&
                              r.courseId != _courseFilter) {
                            return false;
                          }
                          if (_statusFilter != null &&
                              r.status != _statusFilter) {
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
                                rows: filtered
                                    .take(AppLayout.adminTableRowLimit)
                                    .map((r) {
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
                                            if (r.status ==
                                                ResultStatus.submitted)
                                              TextButton(
                                                onPressed: () =>
                                                    _updateStatus(
                                                  r,
                                                  ResultStatus.approved,
                                                  admin.uid,
                                                  code,
                                                ),
                                                child: const Text('Approve'),
                                              ),
                                            if (r.status ==
                                                    ResultStatus.submitted ||
                                                r.status ==
                                                    ResultStatus.approved) ...[
                                              TextButton(
                                                onPressed: () =>
                                                    _rejectDialog(
                                                  r,
                                                  admin.uid,
                                                  code,
                                                ),
                                                child: const Text('Reject'),
                                              ),
                                              FilledButton.tonal(
                                                onPressed: () =>
                                                    _updateStatus(
                                                  r,
                                                  ResultStatus.published,
                                                  admin.uid,
                                                  code,
                                                ),
                                                child: const Text('Publish'),
                                              ),
                                            ],
                                            if (r.status ==
                                                ResultStatus.published)
                                              TextButton(
                                                onPressed: () =>
                                                    _confirmUnpublish(
                                                  r,
                                                  admin.uid,
                                                  code,
                                                ),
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
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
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
