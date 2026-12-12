import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/widgets/notifications_screen.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';
import '../../services/course_service.dart';
import 'attendance_tab.dart';
import 'home_tab.dart';
import 'my_courses_tab.dart';
import 'profile_tab.dart';

class TeacherHome extends StatefulWidget {
  const TeacherHome({super.key});

  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends State<TeacherHome> {
  final _courseService = CourseService();
  int _selectedIndex = 0;

  static const _titles = ['Dashboard', 'Courses', 'Attendance', 'Profile'];

  static const _tabs = [
    TeacherHomeTab(),
    TeacherMyCoursesTab(),
    TeacherAttendanceTab(),
    TeacherProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();

    return StreamBuilder<List<CourseModel>>(
      stream: _courseService.watchTeacherCourses(user.uid),
      builder: (context, snap) {
        final courseIds = (snap.data ?? const <CourseModel>[])
            .map((c) => c.id)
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
                icon: Icon(Icons.class_outlined),
                selectedIcon: Icon(Icons.class_),
                label: 'Courses',
              ),
              NavigationDestination(
                icon: Icon(Icons.fact_check_outlined),
                selectedIcon: Icon(Icons.fact_check),
                label: 'Attendance',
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
