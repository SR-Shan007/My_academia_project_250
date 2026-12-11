import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/config_service.dart';

class AdminProfilePage extends StatefulWidget {
  const AdminProfilePage({super.key});

  @override
  State<AdminProfilePage> createState() => _AdminProfilePageState();
}

class _AdminProfilePageState extends State<AdminProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _configService = ConfigService();
  final _portalUrlController = TextEditingController();

  bool _initialized = false;
  bool _isSavingUrl = false;
  bool _isSigningOut = false;

  @override
  void dispose() {
    _portalUrlController.dispose();
    super.dispose();
  }

  Future<void> _savePortalUrl() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSavingUrl = true);
    try {
      await _configService.updateResultPortalUrl(_portalUrlController.text);
      if (mounted) {
        AppUtils.showSuccessSnackBar(context, 'Result portal URL saved.');
      }
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Could not save result portal URL.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingUrl = false);
    }
  }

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

    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                  const SizedBox(height: AppSpacing.md),
                  Chip(label: Text('Role: ${user.role}')),
                  const SizedBox(height: AppSpacing.lg),
                  PrimaryButton(
                    label: 'Log out',
                    icon: Icons.logout,
                    isLoading: _isSigningOut,
                    expand: false,
                    onPressed: _signOut,
                  ),
                ],
              ),
            ),
            const SectionHeader(title: 'App Settings'),
            StreamBuilder<String>(
              stream: _configService.watchResultPortalUrl(),
              builder: (context, snapshot) {
                if (!_initialized && snapshot.hasData) {
                  _portalUrlController.text = snapshot.data!;
                  _initialized = true;
                }

                return AppCard(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Student Result Portal URL',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Shown in the Student Profile "View result" button.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _portalUrlController,
                          decoration: const InputDecoration(
                            labelText: 'Result Portal URL',
                            hintText: 'https://results.university.edu',
                          ),
                          validator: AppUtils.validateOptionalUrl,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        PrimaryButton(
                          label: 'Save URL',
                          icon: Icons.save_outlined,
                          isLoading: _isSavingUrl,
                          expand: false,
                          onPressed: _savePortalUrl,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
