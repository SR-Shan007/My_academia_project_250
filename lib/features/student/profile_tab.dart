import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/config_service.dart';

class StudentProfileTab extends StatefulWidget {
  const StudentProfileTab({super.key});

  @override
  State<StudentProfileTab> createState() => _StudentProfileTabState();
}

class _StudentProfileTabState extends State<StudentProfileTab> {
  final _configService = ConfigService();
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
              Text(
                user.email,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (user.studentId != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Student ID: ${user.studentId}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              if (user.department != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Department: ${user.department}',
                  style: theme.textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              Chip(label: Text('Role: ${user.role}')),
            ],
          ),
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
                    ? 'View result (not configured)'
                    : 'View result',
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
