import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/user_service.dart';
import 'course_dialogs.dart';

class AdminCoursesPage extends StatefulWidget {
  const AdminCoursesPage({super.key});

  @override
  State<AdminCoursesPage> createState() => _AdminCoursesPageState();
}

class _AdminCoursesPageState extends State<AdminCoursesPage> {
  final _courseService = CourseService();
  int _retrySeed = 0;

  Future<void> _deleteCourse(CourseModel course) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Course',
      message: 'Delete "${course.code} — ${course.name}"?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;

    try {
      await _courseService.deleteCourse(course.id);
      if (mounted) AppUtils.showSuccessSnackBar(context, 'Course deleted.');
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Could not delete course.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final userService = context.read<UserService>();

    return StreamBuilder<List<UserModel>>(
      key: ValueKey(_retrySeed),
      stream: userService.watchAllUsers(),
      builder: (context, userSnap) {
        if (userSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading courses...');
        }
        if (userSnap.hasError) {
          return ErrorState(
            message: 'Could not load users.',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final users = userSnap.data ?? const <UserModel>[];
        final usersById = {for (final u in users) u.uid: u};
        final teachers = users.where((u) => u.isTeacher).toList();
        final students = users.where((u) => u.isStudent).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: PrimaryButton(
                label: 'New Course',
                icon: Icons.add,
                expand: false,
                onPressed: () {
                  if (teachers.isEmpty) {
                    AppUtils.showErrorSnackBar(
                      context,
                      'Add at least one teacher account before creating a course.',
                    );
                    return;
                  }
                  CourseFormDialog.show(context, teachers: teachers);
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Expanded(
              child: StreamBuilder<List<CourseModel>>(
                stream: _courseService.watchAllCourses(),
                builder: (context, courseSnap) {
                  if (courseSnap.connectionState == ConnectionState.waiting) {
                    return const LoadingView();
                  }
                  if (courseSnap.hasError) {
                    return ErrorState(
                      message: 'Could not load courses.',
                      retry: () => setState(() => _retrySeed++),
                    );
                  }

                  final courses = courseSnap.data ?? const <CourseModel>[];
                  if (courses.isEmpty) {
                    return const EmptyState(
                      icon: Icons.menu_book_outlined,
                      message: 'No courses yet. Click "New Course" to add one.',
                    );
                  }

                  return AppCard(
                    padding: EdgeInsets.zero,
                    child: SingleChildScrollView(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Code')),
                            DataColumn(label: Text('Name')),
                            DataColumn(label: Text('Credit')),
                            DataColumn(label: Text('Teacher')),
                            DataColumn(label: Text('Materials')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: courses.map((course) {
                            final teacher = usersById[course.teacherId];
                            return DataRow(
                              cells: [
                                DataCell(Text(course.code)),
                                DataCell(Text(course.name)),
                                DataCell(Text(course.formattedCredit)),
                                DataCell(
                                  Text(teacher?.name ?? 'Unassigned'),
                                ),
                                DataCell(
                                  Text('${course.materials.length} links'),
                                ),
                                DataCell(
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () =>
                                            ManageMaterialsDialog.show(
                                          context,
                                          course: course,
                                        ),
                                        icon: const Icon(
                                          Icons.folder_copy_outlined,
                                          size: 18,
                                        ),
                                        label: const Text('Materials'),
                                      ),
                                      TextButton.icon(
                                        onPressed: () =>
                                            ManageStudentsDialog.show(
                                          context,
                                          course: course,
                                          students: students,
                                        ),
                                        icon: const Icon(
                                          Icons.group_outlined,
                                          size: 18,
                                        ),
                                        label: const Text('Students'),
                                      ),
                                      IconButton(
                                        tooltip: 'Edit',
                                        icon: const Icon(Icons.edit_outlined),
                                        onPressed: () => CourseFormDialog.show(
                                          context,
                                          teachers: teachers,
                                          existing: course,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Delete',
                                        icon: const Icon(Icons.delete_outline),
                                        onPressed: () => _deleteCourse(course),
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
  }
}
