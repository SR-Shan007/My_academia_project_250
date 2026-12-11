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

    return StreamBuilder<List<CourseModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchTeacherCourses(user.uid),
      builder: (context, courseSnap) {
        if (courseSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading your schedule...');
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
            message: 'No courses assigned to you yet.',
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
                message: 'Could not load upcoming events.',
                retry: () => setState(() => _retrySeed++),
              );
            }

            final now = DateTime.now();
            final startOfToday = DateTime(now.year, now.month, now.day);
            final upcoming = (eventSnap.data ?? const <EventModel>[])
                .where((e) => !e.dateTime.isBefore(startOfToday))
                .toList();

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: PrimaryButton(
                    label: 'Add event',
                    icon: Icons.add,
                    onPressed: () => EventFormDialog.show(
                      context,
                      courses: courses,
                      createdBy: user.uid,
                    ),
                  ),
                ),
                Expanded(
                  child: upcoming.isEmpty
                      ? const EmptyState(
                          icon: Icons.event_note_outlined,
                          message: 'No upcoming events scheduled.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          itemCount: upcoming.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: AppSpacing.sm),
                          itemBuilder: (context, index) {
                            final event = upcoming[index];
                            final course = coursesById[event.courseId];
                            final courseLabel = course != null
                                ? '${course.code} • ${course.name}'
                                : 'Course';

                            return EventTile(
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
                                      createdBy: user.uid,
                                      existing: event,
                                    );
                                  } else if (action == 'delete') {
                                    _deleteEvent(event);
                                  }
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Edit'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Delete'),
                                  ),
                                ],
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
    );
  }
}
