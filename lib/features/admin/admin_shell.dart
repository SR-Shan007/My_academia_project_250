import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/widgets/widgets.dart';
import '../../models/user_model.dart';
import 'batches_page.dart';
import 'courses_page.dart';
import 'dashboard_page.dart';
import 'exams_page.dart';
import 'materials_page.dart';
import 'notices_page.dart';
import 'profile_page.dart';
import 'results_page.dart';
import 'routine_page.dart';
import 'students_page.dart';
import 'teachers_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;

  static const _destinations = <NavigationRailDestination>[
    NavigationRailDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: Text('Dashboard'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.school_outlined),
      selectedIcon: Icon(Icons.school),
      label: Text('Students'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.groups_outlined),
      selectedIcon: Icon(Icons.groups),
      label: Text('Batches'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.person_outline),
      selectedIcon: Icon(Icons.person),
      label: Text('Teachers'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.menu_book_outlined),
      selectedIcon: Icon(Icons.menu_book),
      label: Text('Courses'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.schedule_outlined),
      selectedIcon: Icon(Icons.schedule),
      label: Text('Routine'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.event_note_outlined),
      selectedIcon: Icon(Icons.event_note),
      label: Text('Exams'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.folder_outlined),
      selectedIcon: Icon(Icons.folder),
      label: Text('Materials'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.campaign_outlined),
      selectedIcon: Icon(Icons.campaign),
      label: Text('Notices'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.grading_outlined),
      selectedIcon: Icon(Icons.grading),
      label: Text('Results'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.notifications_outlined),
      selectedIcon: Icon(Icons.notifications),
      label: Text('Notifications'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.account_circle_outlined),
      selectedIcon: Icon(Icons.account_circle),
      label: Text('Profile'),
    ),
  ];

  Widget _buildPage(UserModel admin) {
    switch (_selectedIndex) {
      case 0:
        return const AdminDashboardPage();
      case 1:
        return const AdminStudentsPage();
      case 2:
        return const AdminBatchesPage();
      case 3:
        return const AdminTeachersPage();
      case 4:
        return const AdminCoursesPage();
      case 5:
        return const AdminRoutinePage();
      case 6:
        return const AdminExamsPage();
      case 7:
        return const AdminMaterialsPage();
      case 8:
        return const AdminNoticesPage();
      case 9:
        return const AdminResultsPage();
      case 10:
        return Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: NotificationsScreen(
            courseIds: const <String>{},
            user: admin,
            embedded: true,
          ),
        );
      case 11:
      default:
        return const AdminProfilePage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final admin = context.watch<UserModel>();
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final useDrawer = width < 800;
    final extended = width >= 1100;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Academia — Admin Portal'),
        actions: [
          NotificationBell(
            courseIds: const <String>{},
            onTap: () => setState(() => _selectedIndex = 10),
          ),
          const SizedBox(width: AppSpacing.sm),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              child: Text(
                admin.name,
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ),
      drawer: useDrawer
          ? Drawer(
              child: SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                theme.colorScheme.primaryContainer,
                            child: Icon(
                              Icons.school,
                              color: theme.colorScheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'My Academia',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Admin Portal',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _destinations.length,
                        itemBuilder: (context, i) {
                          final d = _destinations[i];
                          final selected = i == _selectedIndex;
                          return ListTile(
                            leading: selected ? d.selectedIcon : d.icon,
                            title: d.label,
                            selected: selected,
                            onTap: () {
                              setState(() => _selectedIndex = i);
                              Navigator.of(context).pop();
                            },
                          );
                        },
                      ),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.admin_panel_settings_outlined),
                      title: Text(
                        admin.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        admin.email,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall,
                      ),
                      onTap: () {
                        setState(() => _selectedIndex = 11);
                        Navigator.of(context).pop();
                      },
                    ),
                  ],
                ),
              ),
            )
          : null,
      body: Row(
        children: [
          if (!useDrawer) ...[
            SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.sizeOf(context).height - kToolbarHeight,
                ),
                child: IntrinsicHeight(
                  child: NavigationRail(
                    selectedIndex: _selectedIndex,
                    extended: extended,
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                        horizontal: AppSpacing.sm,
                      ),
                      child: extended
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.school,
                                  color: theme.colorScheme.primary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  'My Academia',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            )
                          : Icon(
                              Icons.school,
                              color: theme.colorScheme.primary,
                            ),
                    ),
                    trailing: Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(
                            bottom: AppSpacing.md,
                            left: AppSpacing.sm,
                            right: AppSpacing.sm,
                          ),
                          child: extended
                              ? InkWell(
                                  borderRadius:
                                      BorderRadius.circular(AppRadii.card),
                                  onTap: () =>
                                      setState(() => _selectedIndex = 11),
                                  child: Padding(
                                    padding: const EdgeInsets.all(AppSpacing.sm),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircleAvatar(
                                          radius: 16,
                                          backgroundColor: theme
                                              .colorScheme.primaryContainer,
                                          child: Text(
                                            admin.name.isNotEmpty
                                                ? admin.name[0].toUpperCase()
                                                : 'A',
                                            style: TextStyle(
                                              color: theme.colorScheme
                                                  .onPrimaryContainer,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.sm),
                                        SizedBox(
                                          width: 120,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                admin.name,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme.labelMedium
                                                    ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              Text(
                                                'Admin',
                                                style:
                                                    theme.textTheme.labelSmall,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : IconButton(
                                  tooltip: admin.name,
                                  icon: const Icon(
                                    Icons.admin_panel_settings_outlined,
                                  ),
                                  onPressed: () =>
                                      setState(() => _selectedIndex = 11),
                                ),
                        ),
                      ),
                    ),
                    onDestinationSelected: (i) =>
                        setState(() => _selectedIndex = i),
                    destinations: _destinations,
                  ),
                ),
              ),
            ),
            const VerticalDivider(width: 1),
          ],
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppLayout.adminContentMaxWidth,
                ),
                child: _buildPage(admin),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
