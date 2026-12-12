import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/event_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/event_service.dart';
import 'event_form_dialog.dart';

class TeacherHomeTab extends StatefulWidget {
  const TeacherHomeTab({super.key});

  @override
  State<TeacherHomeTab> createState() => _TeacherHomeTabState();
}

class _TeacherHomeTabState extends State<TeacherHomeTab> {
  final _courseService = CourseService();
  final _eventService = EventService();
  String _selectedType = 'all';
  int _retrySeed = 0;

  Future<void> _deleteEvent(EventModel event) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Delete Event',
      message: 'Delete "${event.title}"?',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (!confirmed) return;

    try {
      await _eventService.deleteEvent(event.id);
      if (mounted) AppUtils.showSuccessSnackBar(context, 'Event deleted.');
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Could not delete event.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return StreamBuilder<List<CourseModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchTeacherCourses(user.uid),
      builder: (context, courseSnap) {
        if (courseSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading dashboard...');
        }
        if (courseSnap.hasError) {
          return ErrorState(
            message: 'Could not load your assigned courses.',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final courses = courseSnap.data ?? const <CourseModel>[];
        if (courses.isEmpty) {
          return const EmptyState(
            icon: Icons.class_outlined,
            message:
                'No courses yet. You can add a course from Attendance Management or contact an admin.',
          );
        }

        final coursesById = {for (final c in courses) c.id: c};
        final courseIds = courses.map((c) => c.id).toList();

        return StreamBuilder<List<EventModel>>(
          stream: _eventService.watchEventsForCourses(courseIds),
          builder: (context, eventSnap) {
            if (eventSnap.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }
            if (eventSnap.hasError) {
              return ErrorState(
                message: 'Could not load schedule events.',
                retry: () => setState(() => _retrySeed++),
              );
            }

            final allEvents = eventSnap.data ?? const <EventModel>[];
            final classes = allEvents
                .where((e) => e.type == EventTypes.classSession)
                .toList();
            final exams =
                allEvents.where((e) => e.type == EventTypes.exam).toList();
            final assignments = allEvents
                .where((e) => e.type == EventTypes.assignment)
                .toList();

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome, ${user.name}',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '${courses.length} courses • '
                        '${classes.length} classes • '
                        '${exams.length} exams • '
                        '${assignments.length} assignments',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                PrimaryButton(
                  label: 'Add Class / Exam / Assignment',
                  icon: Icons.add,
                  onPressed: () => EventFormDialog.show(
                    context,
                    courses: courses,
                    createdBy: user.uid,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('All'),
                        selected: _selectedType == 'all',
                        onSelected: (_) =>
                            setState(() => _selectedType = 'all'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ChoiceChip(
                        label: Text('Classes (${classes.length})'),
                        selected: _selectedType == EventTypes.classSession,
                        onSelected: (_) => setState(
                          () => _selectedType = EventTypes.classSession,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ChoiceChip(
                        label: Text('Exams (${exams.length})'),
                        selected: _selectedType == EventTypes.exam,
                        onSelected: (_) =>
                            setState(() => _selectedType = EventTypes.exam),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ChoiceChip(
                        label: Text('Assignments (${assignments.length})'),
                        selected: _selectedType == EventTypes.assignment,
                        onSelected: (_) => setState(
                          () => _selectedType = EventTypes.assignment,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_selectedType == 'all' ||
                    _selectedType == EventTypes.classSession) ...[
                  const SectionHeader(title: 'Class Information'),
                  ..._buildGroup(
                    classes,
                    courses,
                    coursesById,
                    user.uid,
                    emptyMessage: 'No class schedules added yet.',
                  ),
                ],
                if (_selectedType == 'all' ||
                    _selectedType == EventTypes.exam) ...[
                  const SectionHeader(title: 'Examination Information'),
                  ..._buildGroup(
                    exams,
                    courses,
                    coursesById,
                    user.uid,
                    emptyMessage: 'No examination schedules added yet.',
                  ),
                ],
                if (_selectedType == 'all' ||
                    _selectedType == EventTypes.assignment) ...[
                  const SectionHeader(title: 'Assignment Information'),
                  ..._buildGroup(
                    assignments,
                    courses,
                    coursesById,
                    user.uid,
                    emptyMessage: 'No assignments added yet.',
                  ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  List<Widget> _buildGroup(
    List<EventModel> events,
    List<CourseModel> courses,
    Map<String, CourseModel> coursesById,
    String teacherUid, {
    required String emptyMessage,
  }) {
    if (events.isEmpty) {
      return [
        AppCard(
          child: Text(
            emptyMessage,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      ];
    }

    return events.map((event) {
      final course = coursesById[event.courseId];
      final courseLabel =
          course != null ? '${course.code} • ${course.name}' : 'Course';

      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: EventTile(
          type: event.type,
          title: event.title,
          courseName: courseLabel,
          dateTime: event.dateTime,
          note: event.note,
          trailing: PopupMenuButton<String>(
            onSelected: (action) {
              if (action == 'edit') {
                EventFormDialog.show(
                  context,
                  courses: courses,
                  createdBy: teacherUid,
                  existing: event,
                );
              } else if (action == 'delete') {
                _deleteEvent(event);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'edit', child: Text('Edit')),
              PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ),
      );
    }).toList();
  }
}
