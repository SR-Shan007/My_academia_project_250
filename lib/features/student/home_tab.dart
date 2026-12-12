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
  String _selectedFilter = 'all';
  int _retrySeed = 0;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return StreamBuilder<List<EnrollmentModel>>(
      key: ValueKey(_retrySeed),
      stream: _courseService.watchEnrollmentsForStudent(user.uid),
      builder: (context, enrollSnap) {
        if (enrollSnap.connectionState == ConnectionState.waiting) {
          return const LoadingView(message: 'Loading dashboard...');
        }
        if (enrollSnap.hasError) {
          return ErrorState(
            message: 'Could not load your enrollments.',
            retry: () => setState(() => _retrySeed++),
          );
        }

        final courseIds = (enrollSnap.data ?? const <EnrollmentModel>[])
            .map((e) => e.courseId)
            .toList();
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
                    message: 'Could not load academic updates.',
                    retry: () => setState(() => _retrySeed++),
                  );
                }

                final now = DateTime.now();
                final recentCutoff = now.subtract(const Duration(days: 30));
                final allEvents = (eventSnap.data ?? const <EventModel>[])
                    .where((e) => e.dateTime.isAfter(recentCutoff))
                    .toList();

                final classes = allEvents
                    .where((e) => e.type == EventTypes.classSession)
                    .toList()
                  ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

                final exams = allEvents
                    .where((e) => e.type == EventTypes.exam)
                    .toList()
                  ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

                final assignments = allEvents
                    .where((e) => e.type == EventTypes.assignment)
                    .toList()
                  ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

                final upcomingExams =
                    exams.where((e) => !e.dateTime.isBefore(now)).toList();
                final recentExams =
                    exams.where((e) => e.dateTime.isBefore(now)).toList()
                      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));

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
                            '${courseIds.length} enrolled courses • '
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
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _FilterChip(
                            label: 'All',
                            selected: _selectedFilter == 'all',
                            onTap: () =>
                                setState(() => _selectedFilter = 'all'),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _FilterChip(
                            label: 'Classes (${classes.length})',
                            selected: _selectedFilter == EventTypes.classSession,
                            onTap: () => setState(
                              () => _selectedFilter = EventTypes.classSession,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _FilterChip(
                            label: 'Exams (${exams.length})',
                            selected: _selectedFilter == EventTypes.exam,
                            onTap: () =>
                                setState(() => _selectedFilter = EventTypes.exam),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _FilterChip(
                            label: 'Assignments (${assignments.length})',
                            selected: _selectedFilter == EventTypes.assignment,
                            onTap: () => setState(
                              () => _selectedFilter = EventTypes.assignment,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_selectedFilter == 'all' ||
                        _selectedFilter == EventTypes.classSession) ...[
                      const SectionHeader(title: 'Recent & Upcoming Classes'),
                      if (classes.isEmpty)
                        const _SectionEmpty(
                          message: 'No class information available yet.',
                        )
                      else
                        ..._buildEventTiles(
                          classes,
                          coursesById,
                          now: now,
                        ),
                    ],
                    if (_selectedFilter == 'all' ||
                        _selectedFilter == EventTypes.exam) ...[
                      const SectionHeader(
                        title: 'Upcoming & Recent Examinations',
                      ),
                      if (upcomingExams.isEmpty && recentExams.isEmpty)
                        const _SectionEmpty(
                          message: 'No examination information available yet.',
                        )
                      else ...[
                        ..._buildEventTiles(
                          upcomingExams,
                          coursesById,
                          now: now,
                        ),
                        ..._buildEventTiles(
                          recentExams,
                          coursesById,
                          now: now,
                        ),
                      ],
                    ],
                    if (_selectedFilter == 'all' ||
                        _selectedFilter == EventTypes.assignment) ...[
                      const SectionHeader(
                        title: 'Assignments (Deadlines & Updates)',
                      ),
                      if (assignments.isEmpty)
                        const _SectionEmpty(
                          message: 'No assignment information available yet.',
                        )
                      else
                        ..._buildEventTiles(
                          assignments,
                          coursesById,
                          now: now,
                          isAssignment: true,
                        ),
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
    Map<String, CourseModel> coursesById, {
    required DateTime now,
    bool isAssignment = false,
  }) {
    return events.map((event) {
      final course = coursesById[event.courseId];
      final courseLabel =
          course != null ? '${course.code} • ${course.name}' : 'Course';
      final badge = _statusBadge(context, event, now, isAssignment: isAssignment);

      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: EventTile(
          type: event.type,
          title: event.title,
          courseName: courseLabel,
          dateTime: event.dateTime,
          note: event.note,
          trailing: badge,
        ),
      );
    }).toList();
  }

  Widget _statusBadge(
    BuildContext context,
    EventModel event,
    DateTime now, {
    required bool isAssignment,
  }) {
    final theme = Theme.of(context);
    final diff = event.dateTime.difference(now);
    final String label;
    final Color color;

    if (event.dateTime.isBefore(now)) {
      label = isAssignment ? 'Past deadline' : 'Recent';
      color = theme.colorScheme.onSurfaceVariant;
    } else if (diff.inHours < 24) {
      label = isAssignment ? 'Due soon' : 'Today';
      color = theme.colorScheme.error;
    } else if (diff.inDays <= 3) {
      label = isAssignment ? 'Due in ${diff.inDays}d' : 'Upcoming';
      color = theme.colorScheme.primary;
    } else {
      label = 'Upcoming';
      color = theme.colorScheme.primary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(AppRadii.chip),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}

class _SectionEmpty extends StatelessWidget {
  const _SectionEmpty({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Text(
        message,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
