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
        stream: _semesterService.watchAllSemesters(),
        builder: (context, semSnap) {
          final semesters = semSnap.data ?? const <SemesterModel>[];
          final semMap = {for (final s in semesters) s.id: s.name};
          final activeSem =
              semesters.where((s) => s.isActive).cast<SemesterModel?>().firstOrNull;

          return StreamBuilder<List<UserModel>>(
            stream: _userService.watchUsersByRole(AppRoles.teacher),
            builder: (context, teacherSnap) {
              final teachers = teacherSnap.data ?? const <UserModel>[];
              final teacherMap = {for (final t in teachers) t.uid: t.name};

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Courses & Semesters',
                            style: theme.textTheme.headlineSmall,
                          ),
                          if (activeSem != null) ...[
                            const SizedBox(width: AppSpacing.md),
                            Chip(
                              avatar: const Icon(
                                Icons.check_circle_outline,
                                size: 16,
                              ),
                              label: Text('Active: ${activeSem.name}'),
                            ),
                          ],
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () =>
                                showSemesterManagerDialog(context),
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: const Text('Manage Semesters'),
                          ),
                          const SizedBox(width: AppSpacing.sm),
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
                      onChanged: (v) =>
                          setState(() => _query = v.trim().toLowerCase()),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Expanded(
                    child: StreamBuilder<List<CourseModel>>(
                      stream: _courseService.watchAllCourses(),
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
                            message: 'No courses found.',
                          );
                        }

                        final visible = filtered
                            .take(AppLayout.adminTableRowLimit)
                            .toList();

                        return AppCard(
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
                                        Text(c.batch.isEmpty ? '-' : c.batch),
                                      ),
                                      DataCell(Text(c.formattedCredit)),
                                      DataCell(Text(
                                        semMap[c.semesterId] ?? c.semesterId,
                                      )),
                                      DataCell(Text(
                                        teacherMap[c.teacherId] ?? 'Unassigned',
                                      )),
                                      DataCell(
                                        StatusBadge(
                                          status:
                                              c.offered ? 'active' : 'inactive',
                                          label: c.offered ? 'Offered' : 'Closed',
                                        ),
                                      ),
                                      DataCell(
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              tooltip: 'Edit course',
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                size: 20,
                                              ),
                                              onPressed: () =>
                                                  showAdminCourseFormDialog(
                                                context,
                                                existing: c,
                                                semesters: semesters,
                                                teachers: teachers,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Enroll students',
                                              icon: const Icon(
                                                Icons.group_add_outlined,
                                                size: 20,
                                              ),
                                              onPressed: () =>
                                                  showCourseEnrollmentsDialog(
                                                context,
                                                c,
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Delete course',
                                              icon: const Icon(
                                                Icons.delete_outline,
                                                size: 20,
                                              ),
                                              onPressed: () async {
                                                final ok =
                                                    await ConfirmDialog.show(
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
                                              },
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
}
