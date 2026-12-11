import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/event_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/event_service.dart';

class StudentHomeTab extends StatefulWidget {
  const StudentHomeTab({super.key});

  @override
  State<StudentHomeTab> createState() => _StudentHomeTabState();
}

class _StudentHomeTabState extends State<StudentHomeTab> {
  final _courseService = CourseService();
  final _eventService = EventService();
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();

    return StreamBuilder<List<EnrollmentModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchEnrollmentsForStudent(user.uid),
      builder: (context, enrollSnap) {
        if (enrollSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading upcoming schedule...');
        }
        if (enrollSnap.hasError) {
          return ErrorState(
            message: 'Could not load your enrollments.',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final courseIds =
            (enrollSnap.data ?? const <EnrollmentModel>[]).map((e) => e.courseId).toList();
        if (courseIds.isEmpty) {
          return const EmptyState(
            icon: Icons.event_available_outlined,
            message: 'You are not enrolled in any courses yet.',
          );
        }

        return StreamBuilder<List<CourseModel>>(
          stream: _courseService.watchAllCourses(),
          builder: (context, coursesSnap) {
            if (coursesSnap.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }
            if (coursesSnap.hasError) {
              return ErrorState(
                message: 'Could not load courses.',
                retry: () => setState(() => _retrySeed++),
              );
            }

            final coursesById = {
              for (final c in coursesSnap.data ?? const <CourseModel>[]) c.id: c,
            };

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
                final endOfWindow = startOfToday.add(const Duration(days: 15));

                final upcoming = (eventSnap.data ?? const <EventModel>[])
                    .where(
                      (e) =>
                          !e.dateTime.isBefore(startOfToday) &&
                          e.dateTime.isBefore(endOfWindow),
                    )
                    .toList();

                if (upcoming.isEmpty) {
                  return const EmptyState(
                    icon: Icons.event_note_outlined,
                    message: 'No upcoming events in the next 14 days.',
                  );
                }

                final endOfToday = startOfToday.add(const Duration(days: 1));
                final endOfWeek = startOfToday.add(const Duration(days: 7));

                final todayEvents = <EventModel>[];
                final thisWeekEvents = <EventModel>[];
                final laterEvents = <EventModel>[];

                for (final event in upcoming) {
                  if (event.dateTime.isBefore(endOfToday)) {
                    todayEvents.add(event);
                  } else if (event.dateTime.isBefore(endOfWeek)) {
                    thisWeekEvents.add(event);
                  } else {
                    laterEvents.add(event);
                  }
                }

                return ListView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  children: [
                    if (todayEvents.isNotEmpty) ...[
                      const SectionHeader(title: 'Today'),
                      ..._buildEventTiles(todayEvents, coursesById),
                    ],
                    if (thisWeekEvents.isNotEmpty) ...[
                      const SectionHeader(title: 'This week'),
                      ..._buildEventTiles(thisWeekEvents, coursesById),
                    ],
                    if (laterEvents.isNotEmpty) ...[
                      const SectionHeader(title: 'Later'),
                      ..._buildEventTiles(laterEvents, coursesById),
                    ],
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  List<Widget> _buildEventTiles(
    List<EventModel> events,
    Map<String, CourseModel> coursesById,
  ) {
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
        ),
      );
    }).toList();
  }
}
