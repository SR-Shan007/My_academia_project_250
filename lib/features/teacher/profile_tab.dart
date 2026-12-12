import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/course_service.dart';

class TeacherProfileTab extends StatefulWidget {
  const TeacherProfileTab({super.key});

  @override
  State<TeacherProfileTab> createState() => _TeacherProfileTabState();
}

class _TeacherProfileTabState extends State<TeacherProfileTab> {
  final _courseService = CourseService();
  bool _isSigningOut = false;

  Future<void> _signOut() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Log out',
      message: 'Are you sure you want to log out of your account?',
      confirmLabel: 'Log out',
    );
    if (!confirmed || !mounted) return;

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
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(
                      user.name.isNotEmpty ? user.name[0].toUpperCase() : 'T',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user.name, style: theme.textTheme.titleLarge),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          user.email,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  Chip(label: Text('Role: ${user.role}')),
                  const Chip(
                    avatar: Icon(Icons.verified_outlined, size: 16),
                    label: Text('Email Verified'),
                  ),
                ],
              ),
              const Divider(height: AppSpacing.xl),
              Text(
                'Personal & Professional Information',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _InfoRow(
                label: 'Designation',
                value: user.designation ?? 'Faculty Member',
              ),
              _InfoRow(
                label: 'Employee ID',
                value: user.employeeId ?? 'Not assigned',
              ),
              _InfoRow(
                label: 'Department',
                value: user.department ?? 'Not assigned',
              ),
              _InfoRow(
                label: 'Office Room',
                value: user.officeRoom ?? 'Not set',
              ),
              _InfoRow(
                label: 'Phone',
                value: user.phone ?? 'Not set',
              ),
              _InfoRow(
                label: 'Joined',
                value: AppUtils.formatDate(user.createdAt),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        StreamBuilder<List<CourseModel>>(
          stream: _courseService.watchTeacherCourses(user.uid),
          builder: (context, snapshot) {
            final count = snapshot.data?.length ?? 0;
            return AppCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Assigned / Managed Courses',
                    style: theme.textTheme.bodyMedium,
                  ),
                  Text(
                    '$count',
                    style: theme.textTheme.titleLarge,
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.xl),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
