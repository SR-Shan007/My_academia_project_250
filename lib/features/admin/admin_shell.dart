import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/user_model.dart';
import 'courses_page.dart';
import 'dashboard_page.dart';
import 'notices_page.dart';
import 'profile_page.dart';
import 'user_management_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selectedIndex = 0;

  static const _titles = [
    'Admin Dashboard',
    'Student Management',
    'Teacher Management',
    'Courses & Materials',
    'Academic Notices',
    'Profile & Settings',
  ];

  void _selectIndex(int index) {
    setState(() => _selectedIndex = index);
  }

  List<Widget> get _pages => [
        AdminDashboardPage(onNavigate: _selectIndex),
        const UserManagementPage(
          roleFilter: AppRoles.student,
          titleSingular: 'Student',
          emptyMessage: 'No student accounts found.',
        ),
        const UserManagementPage(
          roleFilter: AppRoles.teacher,
          titleSingular: 'Teacher',
          emptyMessage: 'No teacher accounts found.',
        ),
        const AdminCoursesPage(),
        const AdminNoticesPage(),
        const AdminProfilePage(),
      ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 960;
    final isCompact = width < 600;

    final pages = _pages;

    if (isCompact) {
      return Scaffold(
        appBar: AppBar(title: Text(_titles[_selectedIndex])),
        drawer: Drawer(
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              children: [
                ListTile(
                  leading: Icon(
                    Icons.school_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  title: const Text(AppInfo.appName),
                  subtitle: Text(user.email),
                ),
                const Divider(),
                _drawerItem(0, Icons.dashboard_outlined, 'Dashboard'),
                _drawerItem(1, Icons.school_outlined, 'Students'),
                _drawerItem(2, Icons.person_outline, 'Teachers'),
                _drawerItem(3, Icons.menu_book_outlined, 'Courses & Materials'),
                _drawerItem(4, Icons.campaign_outlined, 'Notices'),
                _drawerItem(5, Icons.account_circle_outlined, 'Profile'),
              ],
            ),
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: pages[_selectedIndex],
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex,
              extended: isWide,
              minExtendedWidth: 230,
              onDestinationSelected: _selectIndex,
              leading: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.lg,
                  horizontal: AppSpacing.sm,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.school_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    if (isWide) ...[
                      const SizedBox(width: AppSpacing.sm),
                      SizedBox(
                        width: 165,
                        child: Text(
                          AppInfo.appName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              destinations: const [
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
                  icon: Icon(Icons.campaign_outlined),
                  selectedIcon: Icon(Icons.campaign),
                  label: Text('Notices'),
                ),
                NavigationRailDestination(
                  icon: Icon(Icons.account_circle_outlined),
                  selectedIcon: Icon(Icons.account_circle),
                  label: Text('Profile'),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppLayout.adminContentMaxWidth,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _titles[_selectedIndex],
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            Text(
                              user.email,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Expanded(child: pages[_selectedIndex]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(int index, IconData icon, String label) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      selected: _selectedIndex == index,
      onTap: () {
        Navigator.of(context).pop();
        _selectIndex(index);
      },
    );
  }
}
