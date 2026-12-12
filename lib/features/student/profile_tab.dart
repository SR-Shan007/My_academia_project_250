import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/course_model.dart';
import '../../models/enrollment_model.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/config_service.dart';
import '../../services/course_service.dart';

class StudentProfileTab extends StatefulWidget {
  const StudentProfileTab({super.key});

  @override
  State<StudentProfileTab> createState() => _StudentProfileTabState();
}

class _StudentProfileTabState extends State<StudentProfileTab> {
  final _configService = ConfigService();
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
                      user.name.isNotEmpty ? user.name[0].toUpperCase() : 'S',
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
                'Personal & Academic Information',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _InfoRow(
                label: 'Student ID',
                value: user.studentId ?? 'Not assigned',
              ),
              _InfoRow(
                label: 'Department',
                value: user.department ?? 'Not assigned',
              ),
              _InfoRow(
                label: 'Batch / Semester',
                value: user.batch ?? 'Not set',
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
        StreamBuilder<List<EnrollmentModel>>(
          stream: _courseService.watchEnrollmentsForStudent(user.uid),
          builder: (context, enrollSnap) {
            final enrollments = enrollSnap.data ?? const <EnrollmentModel>[];
            return StreamBuilder<List<CourseModel>>(
              stream: _courseService.watchAllCourses(),
              builder: (context, courseSnap) {
                final coursesById = {
                  for (final c in courseSnap.data ?? const <CourseModel>[])
                    c.id: c,
                };
                final enrolledCourses = enrollments
                    .map((e) => coursesById[e.courseId])
                    .whereType<CourseModel>()
                    .toList();
                final totalCredits = enrolledCourses.fold<double>(
                  0,
                  (sum, c) => sum + c.credit,
                );
                final formattedCredits =
                    totalCredits == totalCredits.truncateToDouble()
                        ? totalCredits.toInt().toString()
                        : totalCredits.toStringAsFixed(1);

                return AppCard(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Text(
                            '${enrolledCourses.length}',
                            style: theme.textTheme.titleLarge,
                          ),
                          Text(
                            'Courses',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          Text(
                            formattedCredits,
                            style: theme.textTheme.titleLarge,
                          ),
                          Text(
                            'Credits',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        StreamBuilder<String>(
          stream: _configService.watchResultPortalUrl(),
          builder: (context, snapshot) {
            final portalUrl = snapshot.data ?? '';
            return OutlinedButton.icon(
              onPressed: portalUrl.isEmpty
                  ? null
                  : () => AppUtils.openExternalUrl(context, portalUrl),
              icon: const Icon(Icons.open_in_new),
              label: Text(
                portalUrl.isEmpty
                    ? 'View Result (portal link not configured)'
                    : 'View Result',
              ),
            );
          },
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
            width: 130,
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
