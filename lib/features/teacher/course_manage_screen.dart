import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/enrollment_service.dart';
import '../../services/user_service.dart';
import 'assignments_screen.dart';
import 'attendance_sheet_screen.dart';
import 'materials_screen.dart';
import 'results_entry_screen.dart';

class CourseManageScreen extends StatefulWidget {
  const CourseManageScreen({
    super.key,
    required this.course,
    this.semesterName = '',
  });

  final CourseModel course;
  final String semesterName;

  @override
  State<CourseManageScreen> createState() => _CourseManageScreenState();
}

class _CourseManageScreenState extends State<CourseManageScreen> {
  final _courseService = CourseService();
  final _enrollmentService = EnrollmentService();
  late final TextEditingController _classroomCtrl;
  bool _isSavingCode = false;
  int _retrySeed = 0;

  @override
  void initState() {
    super.initState();
    _classroomCtrl = TextEditingController(text: widget.course.classroomCode);
  }

  @override
  void dispose() {
    _classroomCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveClassroomCode(UserModel teacher) async {
    setState(() => _isSavingCode = true);
    try {
      final updated = CourseModel(
        id: widget.course.id,
        code: widget.course.code,
        name: widget.course.name,
        credit: widget.course.credit,
        semesterId: widget.course.semesterId,
        teacherId: widget.course.teacherId,
        batch: widget.course.batch,
        classroomCode: _classroomCtrl.text.trim(),
        department: widget.course.department,
        offered: widget.course.offered,
        createdBy: widget.course.createdBy,
      );
      await _courseService.updateCourse(updated, actorId: teacher.uid);
      if (mounted) {
        AppUtils.showSuccessSnackBar(context, 'Classroom code saved.');
      }
    } catch (e) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Failed to update classroom code: $e',
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingCode = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final teacher = context.watch<UserModel>();
    final userService = context.read<UserService>();
    final theme = Theme.of(context);

    return AppUtils.wrapMobilePreview(
      Scaffold(
        appBar: AppBar(title: Text(widget.course.code)),
        body: SafeArea(
          child: StreamBuilder<List<EnrollmentModel>>(
            key: ValueKey('enroll_$_retrySeed'),
            stream: _enrollmentService
                .watchEnrollmentsForCourse(widget.course.id),
            builder: (context, enrollSnap) {
              if (enrollSnap.connectionState == ConnectionState.waiting) {
                return const LoadingView(
                  message: 'Loading enrolled students...',
                );
              }
              if (enrollSnap.hasError) {
                return ErrorState(
                  message:
                      'Could not load course enrollments: ${enrollSnap.error}',
                  retry: () => setState(() => _retrySeed++),
                );
              }

              final enrolledIds = (enrollSnap.data ?? const <EnrollmentModel>[])
                  .map((e) => e.studentId)
                  .toSet();

              return StreamBuilder<List<UserModel>>(
                key: ValueKey('students_$_retrySeed'),
                stream: userService.watchUsersByRole(AppRoles.student),
                builder: (context, studentsSnap) {
                  if (studentsSnap.connectionState == ConnectionState.waiting) {
                    return const LoadingView(message: 'Loading students...');
                  }
                  if (studentsSnap.hasError) {
                    return ErrorState(
                      message:
                          'Could not load student profiles: ${studentsSnap.error}',
                      retry: () => setState(() => _retrySeed++),
                    );
                  }

                  final students = (studentsSnap.data ?? const <UserModel>[])
                      .where((u) => enrolledIds.contains(u.uid))
                      .toList()
                    ..sort(UserModel.compareByStudentId);

                  return ListView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: [
                      AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.course.name,
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              '${widget.course.code} • ${widget.course.formattedCredit} credits'
                              '${widget.course.batch.isNotEmpty ? ' • Batch ${widget.course.batch}' : ''}'
                              '${widget.semesterName.isNotEmpty ? ' • ${widget.semesterName}' : ''}',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _classroomCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Google Classroom code',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                PrimaryButton(
                                  label: 'Save',
                                  isLoading: _isSavingCode,
                                  expand: false,
                                  onPressed: () => _saveClassroomCode(teacher),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SectionHeader(title: 'Course Tools'),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TeacherMaterialsScreen(
                                  course: widget.course,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.folder_outlined),
                            label: const Text('Materials'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TeacherAssignmentsScreen(
                                  course: widget.course,
                                  students: students,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.assignment_outlined),
                            label: const Text('Assignments'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TeacherResultsEntryScreen(
                                  course: widget.course,
                                  students: students,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.grade_outlined),
                            label: const Text('Results Entry'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AttendanceSheetScreen(
                                  course: widget.course,
                                  students: students,
                                ),
                              ),
                            ),
                            icon: const Icon(Icons.table_chart_outlined),
                            label: const Text('Attendance Report'),
                          ),
                        ],
                      ),
                      SectionHeader(
                        title: 'Enrolled Students (${students.length})',
                      ),
                      if (students.isEmpty)
                        const EmptyState(
                          icon: Icons.people_outline,
                          message: 'No students enrolled in this course yet.',
                        )
                      else
                        AppCard(
                          padding: EdgeInsets.zero,
                          child: ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: students.length,
                            separatorBuilder: (_, __) =>
                                const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final s = students[index];
                              return ListTile(
                                leading: CircleAvatar(
                                  child: Text('${index + 1}'),
                                ),
                                title: Text(s.name),
                                subtitle: Text(
                                  'Reg: ${s.studentId ?? '-'} • Batch ${s.batch ?? '-'}',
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
      ),
    );
  }
}
