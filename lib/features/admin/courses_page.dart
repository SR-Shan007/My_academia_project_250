import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/semester_service.dart';
import '../../services/user_service.dart';
import 'course_dialogs.dart';

class AdminCoursesPage extends StatefulWidget {
  const AdminCoursesPage({super.key});

  @override
  State<AdminCoursesPage> createState() => _AdminCoursesPageState();
}

class _AdminCoursesPageState extends State<AdminCoursesPage> {
  final _courseService = CourseService();
  final _semesterService = SemesterService();
  final _userService = UserService();
  final _searchController = TextEditingController();
  String _query = '';

  int _rowLimit = AppLayout.adminTableRowLimit;
  late final Stream<List<SemesterModel>> _semestersStream;
  late final Stream<List<UserModel>> _teachersStream;
  late final Stream<List<CourseModel>> _coursesStream;

  @override
  void initState() {
    super.initState();
    _semestersStream = _semesterService.watchAllSemesters();
    _teachersStream = _userService.watchUsersByRole(AppRoles.teacher);
    _coursesStream = _courseService.watchAllCourses();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final admin = context.watch<UserModel>();

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: StreamBuilder<List<SemesterModel>>(
        stream: _semestersStream,
        builder: (context, semSnap) {
          final semesters = semSnap.data ?? const <SemesterModel>[];
          final semMap = {for (final s in semesters) s.id: s.name};

          return StreamBuilder<List<UserModel>>(
            stream: _teachersStream,
            builder: (context, teacherSnap) {
              final teachers = teacherSnap.data ?? const <UserModel>[];
              final teacherMap = {for (final t in teachers) t.uid: t.name};

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Courses & Semesters',
                              style: theme.textTheme.headlineSmall,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Manage academic courses, assigned teachers, and semester offerings.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () =>
                                showSemesterManagerDialog(context),
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: const Text('Manage Semesters'),
                          ),
                          FilledButton.icon(
                            onPressed: () => showAdminCourseFormDialog(
                              context,
                              semesters: semesters,
                              teachers: teachers,
                            ),
                            icon: const Icon(Icons.add),
                            label: const Text('Add Course'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: 360,
                    child: SearchField(
                      controller: _searchController,
                      hintText: 'Search by code, name, department...',
                      onChanged: (v) => setState(() {
                        _query = v.trim().toLowerCase();
                        _rowLimit = AppLayout.adminTableRowLimit;
                      }),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(
                    child: StreamBuilder<List<CourseModel>>(
                      stream: _coursesStream,
                      builder: (context, courseSnap) {
                        if (courseSnap.connectionState ==
                            ConnectionState.waiting) {
                          return const LoadingView(
                            message: 'Loading courses...',
                          );
                        }
                        if (courseSnap.hasError) {
                          return const ErrorState(
                            message: 'Could not load courses.',
                          );
                        }
                        final all = courseSnap.data ?? const <CourseModel>[];
                        final filtered = _query.isEmpty
                            ? all
                            : all.where((c) {
                                return c.code.toLowerCase().contains(_query) ||
                                    c.name.toLowerCase().contains(_query) ||
                                    c.department.toLowerCase().contains(_query);
                              }).toList();

                        if (filtered.isEmpty) {
                          return const EmptyState(
                            icon: Icons.menu_book_outlined,
                            title: 'No courses found',
                            message: 'Add a course or clear your search.',
                          );
                        }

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
                                        DataColumn(label: Text('Code')),
                                        DataColumn(label: Text('Name')),
                                        DataColumn(label: Text('Batch')),
                                        DataColumn(label: Text('Credits')),
                                        DataColumn(label: Text('Semester')),
                                        DataColumn(label: Text('Teacher')),
                                        DataColumn(label: Text('Status')),
                                        DataColumn(label: Text('Actions')),
                                      ],
                                      rows: visible.map((c) {
                                        return DataRow(
                                          cells: [
                                            DataCell(Text(c.code)),
                                            DataCell(Text(c.name)),
                                            DataCell(
                                              Text(
                                                c.batch.isEmpty ? '-' : c.batch,
                                              ),
                                            ),
                                            DataCell(Text(c.formattedCredit)),
                                            DataCell(
                                              Text(
                                                semMap[c.semesterId] ??
                                                    c.semesterId,
                                              ),
                                            ),
                                            DataCell(
                                              Text(
                                                teacherMap[c.teacherId] ??
                                                    'Unassigned',
                                              ),
                                            ),
                                            DataCell(
                                              StatusBadge(
                                                status: c.offered
                                                    ? 'active'
                                                    : 'inactive',
                                                label: c.offered
                                                    ? 'Offered'
                                                    : 'Closed',
                                              ),
                                            ),
                                            DataCell(
                                              PopupMenuButton<String>(
                                                tooltip: 'Course actions',
                                                icon: const Icon(
                                                  Icons.more_vert,
                                                  size: 20,
                                                ),
                                                onSelected: (action) async {
                                                  switch (action) {
                                                    case 'edit':
                                                      await showAdminCourseFormDialog(
                                                        context,
                                                        existing: c,
                                                        semesters: semesters,
                                                        teachers: teachers,
                                                      );
                                                      break;
                                                    case 'enroll':
                                                      await showCourseEnrollmentsDialog(
                                                        context,
                                                        c,
                                                      );
                                                      break;
                                                    case 'delete':
                                                      final ok =
                                                          await ConfirmDialog
                                                              .show(
                                                        context,
                                                        title: 'Delete Course',
                                                        message:
                                                            'Delete ${c.code} — ${c.name}?',
                                                        confirmLabel: 'Delete',
                                                        isDestructive: true,
                                                      );
                                                      if (ok) {
                                                        await _courseService
                                                            .deleteCourse(
                                                          c.id,
                                                          c.code,
                                                          admin.uid,
                                                        );
                                                      }
                                                      break;
                                                  }
                                                },
                                                itemBuilder: (_) => const [
                                                  PopupMenuItem(
                                                    value: 'edit',
                                                    child: Text('Edit course'),
                                                  ),
                                                  PopupMenuItem(
                                                    value: 'enroll',
                                                    child:
                                                        Text('Enroll students'),
                                                  ),
                                                  PopupMenuItem(
                                                    value: 'delete',
                                                    child:
                                                        Text('Delete course'),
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
                                padding:
                                    const EdgeInsets.only(top: AppSpacing.sm),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Showing ${visible.length} of ${filtered.length} courses',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                    TextButton(
                                      onPressed: () => setState(
                                        () => _rowLimit +=
                                            AppLayout.adminTableRowLimit,
                                      ),
                                      child: const Text('Show more'),
                                    ),
                                  ],
                                ),
                              ),
                          ],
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
}
