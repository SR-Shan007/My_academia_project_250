import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/user_service.dart';

class AdminTeachersPage extends StatefulWidget {
  const AdminTeachersPage({super.key});

  @override
  State<AdminTeachersPage> createState() => _AdminTeachersPageState();
}

class _AdminTeachersPageState extends State<AdminTeachersPage> {
  final _userService = UserService();
  final _courseService = CourseService();
  final _searchController = TextEditingController();
  String _query = '';

  int _rowLimit = AppLayout.adminTableRowLimit;
  late final Stream<List<UserModel>> _teachersStream;

  @override
  void initState() {
    super.initState();
    _teachersStream = _userService.watchUsersByRole(AppRoles.teacher);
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Teachers', style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Manage faculty profiles, course assignments, and account status.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: 360,
            child: SearchField(
              controller: _searchController,
              hintText: 'Search by name, email, code, department...',
              onChanged: (v) => setState(() {
                _query = v.trim().toLowerCase();
                _rowLimit = AppLayout.adminTableRowLimit;
              }),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: StreamBuilder<List<UserModel>>(
              stream: _teachersStream,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingView(message: 'Loading teachers...');
                }
                if (snapshot.hasError) {
                  return const ErrorState(message: 'Could not load teachers.');
                }
                final all = snapshot.data ?? const <UserModel>[];
                final filtered = _query.isEmpty
                    ? all
                    : all.where((t) {
                        return t.name.toLowerCase().contains(_query) ||
                            t.email.toLowerCase().contains(_query) ||
                            (t.teacherCode ?? '')
                                .toLowerCase()
                                .contains(_query) ||
                            t.department.toLowerCase().contains(_query);
                      }).toList();

                if (filtered.isEmpty) {
                  return const EmptyState(
                    icon: Icons.person_outline,
                    title: 'No teachers found',
                    message: 'Try clearing your search query.',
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
                                DataColumn(label: Text('Name')),
                                DataColumn(label: Text('Department')),
                                DataColumn(label: Text('Phone')),
                                DataColumn(label: Text('Email')),
                                DataColumn(label: Text('Status')),
                                DataColumn(label: Text('Actions')),
                              ],
                              rows: visible.map((t) {
                                return DataRow(
                                  cells: [
                                    DataCell(Text(t.name)),
                                    DataCell(
                                      Text(
                                        t.department.isEmpty
                                            ? '-'
                                            : t.department,
                                      ),
                                    ),
                                    DataCell(
                                      Text(t.phone.isEmpty ? '-' : t.phone),
                                    ),
                                    DataCell(Text(t.email)),
                                    DataCell(
                                      StatusBadge(
                                        status:
                                            t.active ? 'active' : 'inactive',
                                      ),
                                    ),
                                    DataCell(
                                      PopupMenuButton<String>(
                                        tooltip: 'Teacher actions',
                                        icon: const Icon(
                                          Icons.more_vert,
                                          size: 20,
                                        ),
                                        onSelected: (action) {
                                          switch (action) {
                                            case 'edit':
                                              _openEditTeacherDialog(
                                                context,
                                                t,
                                              );
                                              break;
                                            case 'assign':
                                              _openAssignCoursesDialog(
                                                context,
                                                t,
                                                admin.uid,
                                              );
                                              break;
                                            case 'toggle':
                                              _toggleActive(t);
                                              break;
                                          }
                                        },
                                        itemBuilder: (_) => [
                                          const PopupMenuItem(
                                            value: 'edit',
                                            child: Text('Edit dept / phone'),
                                          ),
                                          const PopupMenuItem(
                                            value: 'assign',
                                            child: Text('Assign courses'),
                                          ),
                                          PopupMenuItem(
                                            value: 'toggle',
                                            child: Text(
                                              t.active
                                                  ? 'Deactivate'
                                                  : 'Activate',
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
                              'Showing ${visible.length} of ${filtered.length} teachers',
                              style: theme.textTheme.bodySmall,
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
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _toggleActive(UserModel teacher) async {
    final next = !teacher.active;
    final ok = await ConfirmDialog.show(
      context,
      title: next ? 'Activate Teacher' : 'Deactivate Teacher',
      message: '${next ? 'Activate' : 'Deactivate'} ${teacher.name}?',
      confirmLabel: next ? 'Activate' : 'Deactivate',
      isDestructive: !next,
    );
    if (!ok || !mounted) return;
    await _userService.setUserActive(uid: teacher.uid, active: next);
    if (mounted) {
      AppUtils.showSuccessSnackBar(
        context,
        '${teacher.name} ${next ? 'activated' : 'deactivated'}.',
      );
    }
  }

  Future<void> _openEditTeacherDialog(
    BuildContext context,
    UserModel teacher,
  ) async {
    final deptCtrl = TextEditingController(text: teacher.department);
    final phoneCtrl = TextEditingController(text: teacher.phone);
    final codeCtrl = TextEditingController(text: teacher.teacherCode ?? '');
    final desigCtrl = TextEditingController(text: teacher.designation ?? '');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit Teacher — ${teacher.name}'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: deptCtrl,
                  decoration: const InputDecoration(labelText: 'Department'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: phoneCtrl,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Teacher Code (optional)',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: desigCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Designation (optional)',
                  ),
                ),
              ],
            ),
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
                uid: teacher.uid,
                fields: {
                  'department': deptCtrl.text.trim(),
                  'phone': phoneCtrl.text.trim(),
                  'teacherCode': codeCtrl.text.trim(),
                  'designation': desigCtrl.text.trim(),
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

  Future<void> _openAssignCoursesDialog(
    BuildContext context,
    UserModel teacher,
    String adminUid,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Assign Courses — ${teacher.name}'),
        content: SizedBox(
          width: 480,
          height: 400,
          child: StreamBuilder<List<CourseModel>>(
            stream: _courseService.watchAllCourses(),
            builder: (context, snapshot) {
              final courses = snapshot.data ?? const <CourseModel>[];
              if (courses.isEmpty) {
                return const Center(child: Text('No courses created yet.'));
              }
              return ListView.builder(
                itemCount: courses.length,
                itemBuilder: (context, i) {
                  final c = courses[i];
                  final assigned = c.teacherId == teacher.uid;
                  return CheckboxListTile(
                    value: assigned,
                    title: Text('${c.code} — ${c.name}'),
                    subtitle: Text(
                      '${c.formattedCredit} credits${c.batch.isNotEmpty ? ' • Batch ${c.batch}' : ''}',
                    ),
                    onChanged: (checked) async {
                      final updated = CourseModel(
                        id: c.id,
                        code: c.code,
                        name: c.name,
                        credit: c.credit,
                        semesterId: c.semesterId,
                        teacherId: checked == true ? teacher.uid : '',
                        batch: c.batch,
                        classroomCode: c.classroomCode,
                        department: c.department,
                        offered: c.offered,
                        createdBy: c.createdBy,
                      );
                      await _courseService.updateCourse(
                        updated,
                        actorId: adminUid,
                        previousTeacherId: c.teacherId,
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
}
