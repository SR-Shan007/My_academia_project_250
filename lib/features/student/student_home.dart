import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/notifications_screen.dart';
import '../../models/enrollment_model.dart';
import '../../models/user_model.dart';
import '../../services/enrollment_service.dart';
import 'courses_tab.dart';
import 'home_tab.dart';
import 'notices_tab.dart';
import 'profile_tab.dart';

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  final _enrollmentService = EnrollmentService();
  int _selectedIndex = 0;

  static const _titles = ['Dashboard', 'Courses', 'Notices', 'Profile'];

  static const _tabs = [
    StudentHomeTab(),
    StudentCoursesTab(),
    StudentNoticesTab(),
    StudentProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();

    return StreamBuilder<List<EnrollmentModel>>(
      stream: _enrollmentService.watchEnrollmentsForStudent(user.uid),
      builder: (context, snap) {
        final courseIds = (snap.data ?? const <EnrollmentModel>[])
            .map((e) => e.courseId)
            .toSet();

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_selectedIndex]),
            actions: [
              NotificationBell(courseIds: courseIds),
            ],
          ),
          body: SafeArea(
            child: IndexedStack(
              index: _selectedIndex,
              children: _tabs,
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.book_outlined),
                selectedIcon: Icon(Icons.book),
                label: 'Courses',
              ),
              NavigationDestination(
                icon: Icon(Icons.campaign_outlined),
                selectedIcon: Icon(Icons.campaign),
                label: 'Notices',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}
