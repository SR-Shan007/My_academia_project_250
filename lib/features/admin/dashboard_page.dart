import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/activity_model.dart';
import '../../models/batch_model.dart';
import '../../models/course_model.dart';
import '../../models/semester_model.dart';
import '../../models/user_model.dart';
import '../../services/activity_service.dart';
import '../../services/batch_service.dart';
import '../../services/course_service.dart';
import '../../services/semester_service.dart';
import '../../services/stats_service.dart';
import '../../services/user_service.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final _statsService = StatsService();
  final _userService = UserService();
  final _batchService = BatchService();
  final _courseService = CourseService();
  final _semesterService = SemesterService();
  final _activityService = ActivityService();

  late Future<DashboardStats> _statsFuture;

  @override
  void initState() {
    super.initState();
    _statsFuture = _statsService.fetchDashboardStats();
  }

  void _refresh() {
    setState(() {
      _statsFuture = _statsService.fetchDashboardStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Admin Dashboard', style: theme.textTheme.headlineSmall),
              OutlinedButton.icon(
                onPressed: _refresh,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh stats'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          FutureBuilder<DashboardStats>(
            future: _statsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 120,
                  child: LoadingView(message: 'Loading summary metrics...'),
                );
              }
              if (snapshot.hasError) {
                return ErrorState(
                  message: 'Could not load dashboard counts.',
                  retry: _refresh,
                );
              }
              final stats = snapshot.data!;
              final cards = [
                StatCard(
                  label: 'Total Students',
                  value: '${stats.totalStudents}',
                  icon: Icons.school_outlined,
                  color: const Color(0xFF3F51B5),
                ),
                StatCard(
                  label: 'Total Teachers',
                  value: '${stats.totalTeachers}',
                  icon: Icons.person_outline,
                  color: const Color(0xFF00897B),
                ),
                StatCard(
                  label: 'Total Courses',
                  value: '${stats.totalCourses}',
                  icon: Icons.menu_book_outlined,
                  color: const Color(0xFF5E35B1),
                ),
                StatCard(
                  label: 'Total Semesters',
                  value: '${stats.totalSemesters}',
                  icon: Icons.calendar_today_outlined,
                  color: const Color(0xFF1E88E5),
                ),
                StatCard(
                  label: 'Enrollments',
                  value: '${stats.totalEnrollments}',
                  icon: Icons.how_to_reg_outlined,
                  color: const Color(0xFF2E7D32),
                ),
                StatCard(
                  label: 'Upcoming Exams',
                  value: '${stats.upcomingExams}',
                  icon: Icons.event_note_outlined,
                  color: const Color(0xFFD32F2F),
                ),
              ];
              return LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 900
                      ? 4
                      : (constraints.maxWidth >= 520 ? 2 : 1);
                  final itemWidth =
                      (constraints.maxWidth - AppSpacing.md * (cols - 1)) /
                          cols;
                  return Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.md,
                    children: cards
                        .map((c) => SizedBox(width: itemWidth, child: c))
                        .toList(),
                  );
                },
              );
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          StreamBuilder<List<SemesterModel>>(
            stream: _semesterService.watchAllSemesters(),
            builder: (context, semSnap) {
              final semesters = semSnap.data ?? const <SemesterModel>[];
              final semNames = {for (final s in semesters) s.id: s.name};

              return StreamBuilder<List<BatchModel>>(
                stream: _batchService.watchAllBatches(),
                builder: (context, batchSnap) {
                  final batchToSem = {
                    for (final b in batchSnap.data ?? const <BatchModel>[])
                      b.batch: b.semesterId,
                  };

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 820;
                      final barCard = _StudentsPerSemesterChart(
                        userService: _userService,
                        batchToSemester: batchToSem,
                        semesterNames: semNames,
                      );
                      final pieCard = _CoursesPerSemesterChart(
                        courseService: _courseService,
                        semesterNames: semNames,
                      );

                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: barCard),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(child: pieCard),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          barCard,
                          const SizedBox(height: AppSpacing.lg),
                          pieCard,
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Recent Activities'),
          const SizedBox(height: AppSpacing.sm),
          StreamBuilder<List<ActivityModel>>(
            stream: _activityService.watchRecent(limit: 15),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const LoadingView(message: 'Loading activities...');
              }
              if (snapshot.hasError) {
                return const ErrorState(message: 'Could not load activities.');
              }
              final list = snapshot.data ?? const <ActivityModel>[];
              if (list.isEmpty) {
                return const EmptyState(
                  icon: Icons.history,
                  message: 'No recent activity logged yet.',
                );
              }
              return AppCard(
                padding: EdgeInsets.zero,
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = list[index];
                    return ListTile(
                      leading: const Icon(Icons.bolt_outlined, size: 20),
                      title: Text(item.message),
                      trailing: Text(
                        AppUtils.formatRelativeTime(item.createdAt),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _StudentsPerSemesterChart extends StatelessWidget {
  const _StudentsPerSemesterChart({
    required this.userService,
    required this.batchToSemester,
    required this.semesterNames,
  });

  final UserService userService;
  final Map<String, String> batchToSemester;
  final Map<String, String> semesterNames;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Students per Semester', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          StreamBuilder<List<UserModel>>(
            stream: userService.watchUsersByRole(AppRoles.student),
            builder: (context, snapshot) {
              final students = snapshot.data ?? const <UserModel>[];
              if (students.isEmpty) {
                return const SizedBox(
                  height: 200,
                  child: Center(child: Text('No student data yet.')),
                );
              }
              final counts = <String, int>{};
              for (final s in students) {
                final semId =
                    s.batch != null ? batchToSemester[s.batch!] : null;
                final key = (semId != null && semId.isNotEmpty)
                    ? (semesterNames[semId] ?? semId)
                    : 'Unassigned';
                counts[key] = (counts[key] ?? 0) + 1;
              }
              final entries = counts.entries.toList();
              final maxY = entries
                      .map((e) => e.value)
                      .fold<int>(0, (a, b) => a > b ? a : b) +
                  2;

              return SizedBox(
                height: 220,
                child: BarChart(
                  BarChartData(
                    maxY: maxY.toDouble(),
                    gridData: const FlGridData(show: true),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 32,
                          getTitlesWidget: (value, meta) {
                            final idx = value.toInt();
                            if (idx < 0 || idx >= entries.length) {
                              return const SizedBox.shrink();
                            }
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                entries[idx].key,
                                style: theme.textTheme.labelSmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: List.generate(entries.length, (i) {
                      return BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: entries[i].value.toDouble(),
                            color: theme.colorScheme.primary,
                            width: 24,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      );
                    }),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CoursesPerSemesterChart extends StatelessWidget {
  const _CoursesPerSemesterChart({
    required this.courseService,
    required this.semesterNames,
  });

  final CourseService courseService;
  final Map<String, String> semesterNames;

  static const _palette = [
    Color(0xFF3F51B5),
    Color(0xFF00897B),
    Color(0xFFF57C00),
    Color(0xFF7B1FA2),
    Color(0xFFD32F2F),
    Color(0xFF0288D1),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Courses per Semester', style: theme.textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          StreamBuilder<List<CourseModel>>(
            stream: courseService.watchAllCourses(),
            builder: (context, snapshot) {
              final courses = snapshot.data ?? const <CourseModel>[];
              if (courses.isEmpty) {
                return const SizedBox(
                  height: 200,
                  child: Center(child: Text('No course data yet.')),
                );
              }
              final counts = <String, int>{};
              for (final c in courses) {
                final key = semesterNames[c.semesterId] ??
                    (c.semesterId.isNotEmpty ? c.semesterId : 'Unassigned');
                counts[key] = (counts[key] ?? 0) + 1;
              }
              final entries = counts.entries.toList();

              return SizedBox(
                height: 220,
                child: Row(
                  children: [
                    Expanded(
                      child: PieChart(
                        PieChartData(
                          sectionsSpace: 2,
                          centerSpaceRadius: 36,
                          sections: List.generate(entries.length, (i) {
                            return PieChartSectionData(
                              value: entries[i].value.toDouble(),
                              title: '${entries[i].value}',
                              color: _palette[i % _palette.length],
                              radius: 56,
                              titleStyle: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: List.generate(entries.length, (i) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: _palette[i % _palette.length],
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${entries[i].key} (${entries[i].value})',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
