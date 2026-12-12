import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/course_service.dart';
import '../auth/change_password_screen.dart';

class TeacherProfileTab extends StatefulWidget {
  const TeacherProfileTab({super.key});

  @override
  State<TeacherProfileTab> createState() => _TeacherProfileTabState();
}

class _TeacherProfileTabState extends State<TeacherProfileTab> {
  final _courseService = CourseService();
  bool _isSigningOut = false;

  Future<void> _signOut() async {
    setState(() => _isSigningOut = true);
    try {
      await context.read<AuthService>().signOut();
    } on AuthException catch (e) {
      if (mounted) AppUtils.showErrorSnackBar(context, e.message);
    } catch (_) {
      if (mounted) AppUtils.showErrorSnackBar(context, 'Failed to sign out.');
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserModel>();
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name, style: theme.textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(user.email, style: theme.textTheme.bodyMedium),
              if (user.designation != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text('Designation: ${user.designation}'),
              ],
              if (user.teacherCode != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text('Teacher Code: ${user.teacherCode}'),
              ],
              if (user.department.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text('Department: ${user.department}'),
              ],
              if (user.phone.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text('Phone: ${user.phone}'),
              ],
              const SizedBox(height: AppSpacing.md),
              Chip(label: Text('Role: ${user.role}')),
            ],
          ),
        ),
        const SectionHeader(title: 'Assigned Courses'),
        StreamBuilder<List<CourseModel>>(
          stream: _courseService.watchTeacherCourses(user.uid),
          builder: (context, snap) {
            final courses = snap.data ?? const <CourseModel>[];
            if (courses.isEmpty) {
              return const AppCard(child: Text('No courses assigned yet.'));
            }
            return AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: courses
                    .map(
                      (c) => ListTile(
                        title: Text('${c.code} — ${c.name}'),
                        subtitle: Text('${c.formattedCredit} credits'),
                      ),
                    )
                    .toList(),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => const ChangePasswordScreen(),
            ),
          ),
          icon: const Icon(Icons.lock_reset_outlined),
          label: const Text('Change password'),
        ),
        const SizedBox(height: AppSpacing.md),
        PrimaryButton(
          label: 'Log out',
          icon: Icons.logout,
          isLoading: _isSigningOut,
          onPressed: _signOut,
        ),
      ],
    );
  }
}
