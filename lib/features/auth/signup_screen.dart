import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../services/auth_service.dart';
import 'login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({
    super.key,
    this.initialRole = AppRoles.student,
  });

  final String initialRole;

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _departmentController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late String _selectedSide;
  bool _isLoading = false;
  bool _obscurePassword = true;
  SustEmailInfo? _parsedEmail;

  @override
  void initState() {
    super.initState();
    _selectedSide = widget.initialRole == AppRoles.teacher
        ? AppRoles.teacher
        : AppRoles.student;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _departmentController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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

  void _onEmailChanged(String value) {
    setState(() {
      _parsedEmail = SustEmailParser.tryParse(value);
    });
  }

  void _goToLogin() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(_selectedSide);
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => LoginScreen(initialRole: _selectedSide),
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await context.read<AuthService>().signUp(
            name: _nameController.text,
            email: _emailController.text,
            password: _passwordController.text,
            department: _isStudent ? '' : _departmentController.text,
          );
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(_selectedSide);
      }
    } on AuthException catch (e) {
      if (mounted) AppUtils.showErrorSnackBar(context, e.message);
    } catch (_) {
      if (mounted) {
        AppUtils.showErrorSnackBar(
          context,
          'Could not create account. Please try again.',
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
    final showStudentPreview =
        _isStudent && _parsedEmail != null && _parsedEmail!.isStudent;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goToLogin();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Create Account'),
          leading: BackButton(onPressed: _goToLogin),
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
                        if (!kIsWeb || devPreviewMode) ...[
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
                        Text(
                          _isStudent ? 'Student Sign Up' : 'Teacher Sign Up',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _isStudent
                              ? 'Use your 10-digit @student.sust.edu email'
                              : 'Use your SUST IICT email ending with iict@sust.edu',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        TextFormField(
                          controller: _nameController,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Full name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) =>
                              AppUtils.validateRequired(v, label: 'Full name'),
                        ),
                        if (!_isStudent) ...[
                          const SizedBox(height: AppSpacing.md),
                          TextFormField(
                            controller: _departmentController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Department',
                              prefixIcon: Icon(Icons.apartment_outlined),
                            ),
                            validator: (v) => AppUtils.validateRequired(
                              v,
                              label: 'Department',
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          onChanged: _onEmailChanged,
                          decoration: InputDecoration(
                            labelText: _isStudent
                                ? 'Student Email'
                                : 'Teacher Email',
                            hintText:
                                SustEmailParser.hintForSide(_selectedSide),
                            prefixIcon: const Icon(Icons.email_outlined),
                          ),
                          validator: (v) =>
                              SustEmailParser.validateForSide(v, _selectedSide),
                        ),
                        if (showStudentPreview) ...[
                          const SizedBox(height: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  colorScheme.primaryContainer.withAlpha(110),
                              borderRadius:
                                  BorderRadius.circular(AppRadii.card),
                            ),
                            child: Text(
                              'Batch: ${_parsedEmail!.batch}  •  Roll: ${_parsedEmail!.roll}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.next,
                          autofillHints: const [AutofillHints.newPassword],
                          decoration: InputDecoration(
                            labelText: 'Password',
                            helperText:
                                'Use at least 6 characters (mix letters & numbers)',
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
                          validator: (v) {
                            final req = AppUtils.validateRequired(
                              v,
                              label: 'Password',
                            );
                            if (req != null) return req;
                            if (v!.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextFormField(
                          controller: _confirmPasswordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) =>
                              _isLoading ? null : _submit(),
                          decoration: const InputDecoration(
                            labelText: 'Confirm password',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                          validator: (v) {
                            if (v != _passwordController.text) {
                              return 'Passwords do not match';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: AppSpacing.xl),
                        PrimaryButton(
                          label: 'Sign up & verify email',
                          isLoading: _isLoading,
                          onPressed: _submit,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        TextButton(
                          onPressed: _isLoading ? null : _goToLogin,
                          child: const Text('Already have an account? Sign in'),
                        ),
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
