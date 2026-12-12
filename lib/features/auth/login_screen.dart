import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../services/auth_service.dart';
import 'forgot_password_screen.dart';
import 'signup_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.noticeMessage,
    this.initialRole = AppRoles.student,
  });

  final String? noticeMessage;
  final String initialRole;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late String _selectedSide;
  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _selectedSide = widget.initialRole == AppRoles.teacher
        ? AppRoles.teacher
        : AppRoles.student;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _isStudent => _selectedSide == AppRoles.student;

  void _onSideChanged(String nextSide) {
    if (nextSide == _selectedSide) return;
    setState(() {
      _selectedSide = nextSide;
      // Rebuild Form state to clear validation errors while preserving typed text.
      _formKey = GlobalKey<FormState>();
    });
  }

  Future<void> _openSignup() async {
    final returnedRole = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => SignupScreen(initialRole: _selectedSide),
      ),
    );
    if (returnedRole != null && returnedRole != _selectedSide && mounted) {
      _onSideChanged(returnedRole);
    }
  }

  void _openForgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ForgotPasswordScreen(
          initialRole: (!kIsWeb || devPreviewMode) ? _selectedSide : null,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await context.read<AuthService>().signIn(
            email: _emailController.text,
            password: _passwordController.text,
          );
    } on AuthException catch (e) {
      if (mounted) AppUtils.showErrorSnackBar(context, e.message);
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Could not sign in. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMobile = !kIsWeb || devPreviewMode;

    final subtitle = isMobile
        ? (_isStudent
            ? 'Sign in with your SUST student email'
            : 'Sign in with your SUST IICT teacher email')
        : 'Admin Portal — Sign in';

    final emailLabel = isMobile
        ? (_isStudent ? 'Student Email' : 'Teacher Email')
        : 'Admin Email';

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AppCard(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: AutofillGroup(
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isMobile) ...[
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment<String>(
                                value: AppRoles.student,
                                label: Text('Student'),
                                icon: Icon(Icons.school_outlined),
                              ),
                              ButtonSegment<String>(
                                value: AppRoles.teacher,
                                label: Text('Teacher'),
                                icon: Icon(Icons.person_outline),
                              ),
                            ],
                            selected: {_selectedSide},
                            onSelectionChanged: _isLoading
                                ? null
                                : (selection) =>
                                    _onSideChanged(selection.first),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                        ],
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Column(
                            key: ValueKey('header_${isMobile}_$_selectedSide'),
                            children: [
                              Icon(
                                isMobile
                                    ? (_isStudent
                                        ? Icons.school_outlined
                                        : Icons.co_present_outlined)
                                    : Icons.admin_panel_settings_outlined,
                                size: 44,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(height: AppSpacing.md),
                              Text(
                                'My Academia',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineSmall,
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                subtitle,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (widget.noticeMessage != null) ...[
                          const SizedBox(height: AppSpacing.md),
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              borderRadius:
                                  BorderRadius.circular(AppRadii.card),
                            ),
                            child: Text(
                              widget.noticeMessage!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xl),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(
                            labelText: emailLabel,
                            hintText: isMobile
                                ? SustEmailParser.hintForSide(_selectedSide)
                                : null,
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                          // Login does not validate email suffix; role comes from users/{uid}.
                          validator: AppUtils.validateEmail,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          onFieldSubmitted: (_) => _isLoading ? null : _submit(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Show password'
                                  : 'Hide password',
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                              onPressed: () {
                                setState(
                                  () => _obscurePassword = !_obscurePassword,
                                );
                              },
                            ),
                          ),
                          validator: (v) =>
                              AppUtils.validateRequired(v, label: 'Password'),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: _isLoading ? null : _openForgotPassword,
                            child: const Text('Forgot password?'),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        PrimaryButton(
                          label: isMobile
                              ? (_isStudent
                                  ? 'Sign in as Student'
                                  : 'Sign in as Teacher')
                              : 'Sign in',
                          isLoading: _isLoading,
                          onPressed: _submit,
                        ),
                        if (isMobile) ...[
                          const SizedBox(height: AppSpacing.md),
                          TextButton(
                            onPressed: _isLoading ? null : _openSignup,
                            child: const Text('Create account'),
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
      ),
    );
  }
}
