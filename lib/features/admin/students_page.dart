import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/grading.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/batch_model.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/result_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/batch_service.dart';
import '../../services/course_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/result_service.dart';
import '../../services/semester_service.dart';
import '../../services/user_service.dart';

class AdminStudentsPage extends StatefulWidget {
  const AdminStudentsPage({super.key});

  @override
  State<AdminStudentsPage> createState() => _AdminStudentsPageState();
}

class _AdminStudentsPageState extends State<AdminStudentsPage> {
  final _userService = UserService();
  final _batchService = BatchService();
  final _semesterService = SemesterService();
  final _courseService = CourseService();
  final _enrollmentService = EnrollmentService();
  final _resultService = ResultService();
  final _searchController = TextEditingController();
  String _query = '';
  String? _batchFilter;

  int _rowLimit = AppLayout.adminTableRowLimit;
  late final Stream<List<SemesterModel>> _semestersStream;
  late final Stream<List<BatchModel>> _batchesStream;
  late final Stream<List<UserModel>> _studentsStream;

  @override
  void initState() {
    super.initState();
    _semestersStream = _semesterService.watchAllSemesters();
    _batchesStream = _batchService.watchAllBatches();
    _studentsStream = _userService.watchUsersByRole(AppRoles.student);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: StreamBuilder<List<SemesterModel>>(
        stream: _semestersStream,
        builder: (context, semSnap) {
          final semMap = {
            for (final s in semSnap.data ?? const <SemesterModel>[]) s.id: s.name,
          };

          return StreamBuilder<List<BatchModel>>(
            stream: _batchesStream,
            builder: (context, batchSnap) {
              final batches = batchSnap.data ?? const <BatchModel>[];
              final batchToSem = {for (final b in batches) b.batch: b.semesterId};

              return StreamBuilder<List<UserModel>>(
                stream: _studentsStream,
                builder: (context, snapshot) {
                  final all = snapshot.data ?? const <UserModel>[];
                  final batchOptions = <String>{
                    ...batches.map((b) => b.batch),
                    ...all
                        .map((s) => s.batch ?? '')
                        .where((b) => b.isNotEmpty),
                  }.toList()
                    ..sort((a, b) => b.compareTo(a));

                  final filtered = all.where((u) {
                    if (_batchFilter != null && u.batch != _batchFilter) {
                      return false;
                    }
                    if (_query.isEmpty) return true;
                    return u.name.toLowerCase().contains(_query) ||
                        u.email.toLowerCase().contains(_query) ||
                        (u.studentId ?? '').toLowerCase().contains(_query) ||
                        u.department.toLowerCase().contains(_query);
                  }).toList();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Students', style: theme.textTheme.headlineSmall),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Manage enrolled students, batch assignments, and academic records.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.md,
                        runSpacing: AppSpacing.sm,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 340,
                            child: SearchField(
                              controller: _searchController,
                              hintText: 'Search by name, ID, email, dept...',
                              onChanged: (v) => setState(() {
                                _query = v.trim().toLowerCase();
                                _rowLimit = AppLayout.adminTableRowLimit;
                              }),
                            ),
                          ),
                          SizedBox(
                            width: 200,
                            child: DropdownButtonFormField<String?>(
                              initialValue: _batchFilter,
                              decoration: const InputDecoration(
                                labelText: 'Filter Batch',
                                isDense: true,
                              ),
                              items: [
                                const DropdownMenuItem<String?>(
                                  value: null,
                                  child: Text('All Batches'),
                                ),
                                ...batchOptions.map(
                                  (b) => DropdownMenuItem<String?>(
                                    value: b,
                                    child: Text('Batch $b'),
                                  ),
                                ),
                              ],
                              onChanged: (v) => setState(() {
                                _batchFilter = v;
                                _rowLimit = AppLayout.adminTableRowLimit;
                              }),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Expanded(
                        child: snapshot.connectionState ==
                                ConnectionState.waiting
                            ? const LoadingView(message: 'Loading students...')
                            : snapshot.hasError
                                ? const ErrorState(
                                    message: 'Could not load students.',
                                  )
                                : filtered.isEmpty
                                    ? const EmptyState(
                                        icon: Icons.school_outlined,
                                        title: 'No students found',
                                        message:
                                            'Try clearing your search or batch filter.',
                                      )
                                    : _buildTable(
                                        context,
                                        filtered,
                                        batchToSem,
                                        semMap,
                                      ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildTable(
    BuildContext context,
    List<UserModel> filtered,
    Map<String, String> batchToSem,
    Map<String, String> semMap,
  ) {
    final visible = filtered.take(_rowLimit).toList();
    final hasMore = filtered.length > visible.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: AppCard(
            padding: EdgeInsets.zero,
            child: SingleChildScrollView(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('Student ID')),
                    DataColumn(label: Text('Name')),
                    DataColumn(label: Text('Batch')),
                    DataColumn(label: Text('Semester')),
                    DataColumn(label: Text('Department')),
                    DataColumn(label: Text('Phone')),
                    DataColumn(label: Text('Status')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: visible.map((s) {
                    final semId = s.batch != null ? batchToSem[s.batch!] : null;
                    final semLabel = (semId != null && semId.isNotEmpty)
                        ? (semMap[semId] ?? semId)
                        : '-';
                    return DataRow(
                      cells: [
                        DataCell(Text(s.studentId ?? '-')),
                        DataCell(Text(s.name)),
                        DataCell(Text(s.batch ?? '-')),
                        DataCell(Text(semLabel)),
                        DataCell(
                          Text(s.department.isEmpty ? '-' : s.department),
                        ),
                        DataCell(Text(s.phone.isEmpty ? '-' : s.phone)),
                        DataCell(
                          StatusBadge(
                            status: s.active ? 'active' : 'inactive',
                          ),
                        ),
                        DataCell(
                          PopupMenuButton<String>(
                            tooltip: 'Student actions',
                            icon: const Icon(Icons.more_vert, size: 20),
                            onSelected: (action) {
                              switch (action) {
                                case 'edit':
                                  _openEditStudentDialog(context, s);
                                  break;
                                case 'enroll':
                                  _openEnrollDialog(context, s);
                                  break;
                                case 'history':
                                  _openHistoryDialog(context, s, semMap);
                                  break;
                                case 'toggle':
                                  _toggleActive(s);
                                  break;
                              }
                            },
                            itemBuilder: (_) => [
                              const PopupMenuItem(
                                value: 'edit',
                                child: Text('Edit dept / phone'),
                              ),
                              const PopupMenuItem(
                                value: 'enroll',
                                child: Text('Enroll / Courses'),
                              ),
                              const PopupMenuItem(
                                value: 'history',
                                child: Text('Academic History'),
                              ),
                              PopupMenuItem(
                                value: 'toggle',
                                child: Text(
                                  s.active ? 'Deactivate' : 'Activate',
                                ),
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
          ),
        ),
        if (hasMore)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Showing ${visible.length} of ${filtered.length} students',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                TextButton(
                  onPressed: () => setState(
                    () => _rowLimit += AppLayout.adminTableRowLimit,
                  ),
                  child: const Text('Show more'),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _toggleActive(UserModel student) async {
    final next = !student.active;
    final ok = await ConfirmDialog.show(
      context,
      title: next ? 'Activate Student' : 'Deactivate Student',
      message:
          '${next ? 'Activate' : 'Deactivate'} ${student.name}? ${next ? '' : 'They will be signed out and unable to log in.'}',
      confirmLabel: next ? 'Activate' : 'Deactivate',
      isDestructive: !next,
    );
    if (!ok || !mounted) return;
    await _userService.setUserActive(uid: student.uid, active: next);
    if (mounted) {
      AppUtils.showSuccessSnackBar(
        context,
        '${student.name} ${next ? 'activated' : 'deactivated'}.',
      );
    }
  }

  Future<void> _openEditStudentDialog(
    BuildContext context,
    UserModel student,
  ) async {
    final deptCtrl = TextEditingController(text: student.department);
    final phoneCtrl = TextEditingController(text: student.phone);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit Student — ${student.name}'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Student ID: ${student.studentId ?? '-'}'),
              Text('Batch: ${student.batch ?? '-'} • Roll: ${student.roll ?? '-'}'),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: deptCtrl,
                decoration: const InputDecoration(labelText: 'Department'),
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await _userService.updateUserAsAdmin(
                uid: student.uid,
                fields: {
                  'department': deptCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                },
              );
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _openEnrollDialog(BuildContext context, UserModel student) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Course Enrollments — ${student.name}'),
        content: SizedBox(
          width: 480,
          height: 400,
          child: StreamBuilder<List<CourseModel>>(
            stream: _courseService.watchAllCourses(),
            builder: (context, courseSnap) {
              final courses = courseSnap.data ?? const <CourseModel>[];
              return StreamBuilder<List<EnrollmentModel>>(
                stream: _enrollmentService.watchEnrollmentsForStudent(
                  student.uid,
                ),
                builder: (context, enrollSnap) {
                  final enrolledIds = (enrollSnap.data ?? const [])
                      .map((e) => e.courseId)
                      .toSet();
                  if (courses.isEmpty) {
                    return const Center(child: Text('No courses created yet.'));
                  }
                  return ListView.builder(
                    itemCount: courses.length,
                    itemBuilder: (context, index) {
                      final course = courses[index];
                      final isEnrolled = enrolledIds.contains(course.id);
                      return CheckboxListTile(
                        value: isEnrolled,
                        title: Text('${course.code} — ${course.name}'),
                        subtitle: Text(
                          '${course.formattedCredit} credits${course.batch.isNotEmpty ? ' • Batch ${course.batch}' : ''}',
                        ),
                        onChanged: (checked) async {
                          if (checked == true) {
                            await _enrollmentService.enrollStudent(
                              courseId: course.id,
                              studentId: student.uid,
                              semesterId: course.semesterId,
                            );
                          } else {
                            await _enrollmentService.unenrollStudent(
                              courseId: course.id,
                              studentId: student.uid,
                            );
                          }
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Future<void> _openHistoryDialog(
    BuildContext context,
    UserModel student,
    Map<String, String> semMap,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Academic History — ${student.name}'),
        content: SizedBox(
          width: 560,
          height: 400,
          child: StreamBuilder<List<CourseModel>>(
            stream: _courseService.watchAllCourses(),
            builder: (context, courseSnap) {
              final courseMap = {
                for (final c in courseSnap.data ?? const <CourseModel>[])
                  c.id: c,
              };
              return StreamBuilder<List<ResultModel>>(
                stream: _resultService.watchStudentPublishedResults(student.uid),
                builder: (context, resSnap) {
                  final results = resSnap.data ?? const <ResultModel>[];
                  if (results.isEmpty) {
                    return const Center(
                      child: Text('No published results for this student.'),
                    );
                  }
                  final entries = results
                      .map(
                        (r) => GpaEntry(
                          gradePoint: r.gradePoint,
                          credit: courseMap[r.courseId]?.credit ?? 3.0,
                        ),
                      )
                      .toList();
                  final cgpa = Grading.computeGpa(entries);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CGPA: ${cgpa.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Expanded(
                        child: ListView.separated(
                          itemCount: results.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final r = results[i];
                            final c = courseMap[r.courseId];
                            return ListTile(
                              title: Text(
                                c != null ? '${c.code} — ${c.name}' : r.courseId,
                              ),
                              subtitle: Text(
                                '${semMap[r.semesterId] ?? r.semesterId} • Total: ${r.total}',
                              ),
                              trailing: Text(
                                '${r.grade} (${r.gradePoint.toStringAsFixed(2)})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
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
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
