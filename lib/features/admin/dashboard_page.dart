import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/notice_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import '../../services/notice_service.dart';
import '../../services/user_service.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({
    super.key,
    required this.onNavigate,
  });

  final ValueChanged<int> onNavigate;

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  final _courseService = CourseService();
  final _noticeService = NoticeService();

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<UserModel>();
    final userService = context.read<UserService>();
    final theme = Theme.of(context);

    return StreamBuilder<List<UserModel>>(
      stream: userService.watchAllUsers(),
      builder: (context, userSnap) {
        final users = userSnap.data ?? const <UserModel>[];
        final studentCount = users.where((u) => u.isStudent).length;
        final teacherCount = users.where((u) => u.isTeacher).length;
        final adminCount = users.where((u) => u.isAdmin).length;

        return StreamBuilder<List<CourseModel>>(
          stream: _courseService.watchAllCourses(),
          builder: (context, courseSnap) {
            final courses = courseSnap.data ?? const <CourseModel>[];
            final totalMaterials = courses.fold<int>(
              0,
              (sum, c) => sum + c.materials.length,
            );

            return StreamBuilder<List<NoticeModel>>(
              stream: _noticeService.watchAllNotices(),
              builder: (context, noticeSnap) {
                final notices = noticeSnap.data ?? const <NoticeModel>[];

                return ListView(
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome, ${admin.name}',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'System overview and quick administration for ${AppInfo.appName}.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Wrap(
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.md,
                      children: [
                        _StatCard(
                          icon: Icons.school_outlined,
                          label: 'Students',
                          value: '$studentCount',
                          onTap: () => widget.onNavigate(1),
                        ),
                        _StatCard(
                          icon: Icons.person_outline,
                          label: 'Teachers',
                          value: '$teacherCount',
                          onTap: () => widget.onNavigate(2),
                        ),
                        _StatCard(
                          icon: Icons.menu_book_outlined,
                          label: 'Courses',
                          value: '${courses.length}',
                          onTap: () => widget.onNavigate(3),
                        ),
                        _StatCard(
                          icon: Icons.folder_copy_outlined,
                          label: 'Materials',
                          value: '$totalMaterials',
                          onTap: () => widget.onNavigate(3),
                        ),
                        _StatCard(
                          icon: Icons.campaign_outlined,
                          label: 'Notices',
                          value: '${notices.length}',
                          onTap: () => widget.onNavigate(4),
                        ),
                        _StatCard(
                          icon: Icons.admin_panel_settings_outlined,
                          label: 'Admins',
                          value: '$adminCount',
                          onTap: () => widget.onNavigate(5),
                        ),
                      ],
                    ),
                    const SectionHeader(title: 'System Management'),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        PrimaryButton(
                          label: 'Manage Students',
                          icon: Icons.school_outlined,
                          expand: false,
                          onPressed: () => widget.onNavigate(1),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => widget.onNavigate(2),
                          icon: const Icon(Icons.person_outline),
                          label: const Text('Manage Teachers'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => widget.onNavigate(3),
                          icon: const Icon(Icons.menu_book_outlined),
                          label: const Text('Courses & Materials'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => widget.onNavigate(4),
                          icon: const Icon(Icons.campaign_outlined),
                          label: const Text('Post Notices'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => widget.onNavigate(5),
                          icon: const Icon(Icons.settings_outlined),
                          label: const Text('Result Portal & Profile'),
                        ),
                      ],
                    ),
                    const SectionHeader(title: 'Recent Notices'),
                    if (notices.isEmpty)
                      const AppCard(
                        child: Text('No academic notices published yet.'),
                      )
                    else
                      ...notices.take(3).map(
                            (notice) => Padding(
                              padding:
                                  const EdgeInsets.only(bottom: AppSpacing.sm),
                              child: AppCard(
                                child: ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(notice.title),
                                  subtitle: Text(
                                    notice.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 170,
      child: AppCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.sm),
            Text(value, style: theme.textTheme.headlineSmall),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
