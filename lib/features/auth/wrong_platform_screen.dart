import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../services/auth_service.dart';

class WrongPlatformScreen extends StatefulWidget {
  const WrongPlatformScreen({
    super.key,
    required this.message,
    this.email,
    this.role,
  });

  final String message;
  final String? email;
  final String? role;

  @override
  State<WrongPlatformScreen> createState() => _WrongPlatformScreenState();
}

class _WrongPlatformScreenState extends State<WrongPlatformScreen> {
  bool _isSigningOut = false;

  Future<void> _signOut() async {
    setState(() => _isSigningOut = true);
    try {
      await context.read<AuthService>().signOut();
    } on AuthException catch (e) {
      if (mounted) AppUtils.showErrorSnackBar(context, e.message);
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(context, 'Failed to sign out.');
      }
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.devices_outlined,
                      size: 48,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'My Academia',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      widget.message,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                    if (widget.email != null || widget.role != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        [
                          if (widget.email != null) widget.email!,
                          if (widget.role != null) 'Role: ${widget.role}',
                        ].join(' • '),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.xl),
                    PrimaryButton(
                      label: 'Log out',
                      icon: Icons.logout,
                      isLoading: _isSigningOut,
                      onPressed: _signOut,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
