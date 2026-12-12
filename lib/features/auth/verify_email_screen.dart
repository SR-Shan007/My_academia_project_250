import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../services/auth_service.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.onVerified,
    this.alreadyVerified = false,
  });

  final VoidCallback onVerified;
  final bool alreadyVerified;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _deptCtrl = TextEditingController();

  bool _checking = false;
  bool _resending = false;
  bool _initialized = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nameCtrl.dispose();
    _deptCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final auth = context.read<AuthService>();
    final user = auth.currentUser;
    _nameCtrl.text = auth.pendingName ?? user?.displayName ?? '';
    _deptCtrl.text = auth.pendingDepartment ?? '';
  }

  void _startCooldown() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 30);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _resend() async {
    if (_cooldownSeconds > 0 || _resending) return;
    setState(() => _resending = true);
    try {
      await context.read<AuthService>().resendVerificationEmail();
      if (mounted) {
        _startCooldown();
        AppUtils.showSuccessSnackBar(
          context,
          'Verification email sent. Check your inbox and spam folder.',
        );
      }
    } on AuthException catch (e) {
      if (mounted) AppUtils.showErrorSnackBar(context, e.message);
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  Future<void> _checkVerified() async {
    if (_formKey.currentState != null && !_formKey.currentState!.validate()) {
      return;
    }
    setState(() => _checking = true);
    try {
      final auth = context.read<AuthService>();
      final verified =
          widget.alreadyVerified || await auth.reloadAndCheckVerified();
      if (!verified) {
        if (mounted) {
          AppUtils.showErrorSnackBar(
            context,
            'Email is not verified yet. Open the link in your inbox, then tap "I verified".',
          );
        }
        return;
      }

      final isSelfSignupEmail =
          SustEmailParser.tryParse(auth.currentUser?.email) != null;
      if ((!kIsWeb || devPreviewMode) && isSelfSignupEmail) {
        await auth.createProfileAfterVerification(
          name: _nameCtrl.text.trim().isEmpty ? null : _nameCtrl.text.trim(),
          department:
              _deptCtrl.text.trim().isEmpty ? null : _deptCtrl.text.trim(),
        );
      }
      if (mounted) {
        widget.onVerified();
      }
    } on AuthException catch (e) {
      if (mounted) AppUtils.showErrorSnackBar(context, e.message);
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Could not complete verification. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.read<AuthService>();
    final email = auth.currentUser?.email ?? '';
    final parsed = SustEmailParser.tryParse(email);
    final needsName = _nameCtrl.text.trim().isEmpty;
    final needsTeacherDept =
        parsed?.isTeacher == true && _deptCtrl.text.trim().isEmpty;

    final resendLabel = _resending
        ? 'Sending...'
        : (_cooldownSeconds > 0
            ? 'Resend in ${_cooldownSeconds}s'
            : 'Resend verification email');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify Your Email'),
        actions: [
          TextButton.icon(
            onPressed: () => auth.signOut(),
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Icons.mark_email_unread_outlined,
                        size: 56,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        widget.alreadyVerified
                            ? 'Complete Your Profile'
                            : 'Check Your Inbox',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        widget.alreadyVerified
                            ? 'Your email ($email) is verified. Tap below to finish creating your profile.'
                            : 'We sent a verification link to $email. Open the link in your inbox, then tap "I verified" below.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (needsName) ...[
                        const SizedBox(height: AppSpacing.lg),
                        TextFormField(
                          controller: _nameCtrl,
                          textInputAction: needsTeacherDept
                              ? TextInputAction.next
                              : TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) =>
                              AppUtils.validateRequired(v, label: 'Full name'),
                        ),
                      ],
                      if (needsTeacherDept) ...[
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _deptCtrl,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Department',
                            prefixIcon: Icon(Icons.apartment_outlined),
                          ),
                          validator: (v) =>
                              AppUtils.validateRequired(v, label: 'Department'),
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      PrimaryButton(
                        label: widget.alreadyVerified
                            ? 'Continue'
                            : 'I verified',
                        icon: Icons.verified_outlined,
                        isLoading: _checking,
                        onPressed: _checkVerified,
                      ),
                      if (!widget.alreadyVerified) ...[
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton.icon(
                          onPressed: (_resending || _cooldownSeconds > 0)
                              ? null
                              : _resend,
                          icon: const Icon(Icons.refresh),
                          label: Text(
                            resendLabel,
                            style: const TextStyle(
                              fontFeatures: AppTheme.tabularFigures,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
