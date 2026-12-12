import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../core/widgets/widgets.dart';
import '../../models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/user_service.dart';
import '../admin/admin_shell.dart';
import '../student/student_home.dart';
import '../teacher/teacher_home.dart';
import 'login_screen.dart';
import 'verify_email_screen.dart';
import 'wrong_platform_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  int _retrySeed = 0;
  String? _signOutNotice;

  Future<void> _signOutInactive(AuthService authService) async {
    _signOutNotice =
        'Your account has been deactivated. Contact an administrator.';
    await authService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final userService = context.read<UserService>();

    return StreamBuilder<User?>(
      key: ValueKey(_retrySeed),
      stream: authService.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: LoadingView(message: 'Checking session...'),
          );
        }

        if (authSnapshot.hasError) {
          return Scaffold(
            body: ErrorState(
              message: 'Could not verify your login state.',
              retry: () => setState(() => _retrySeed++),
            ),
          );
        }

        final firebaseUser = authSnapshot.data;
        if (firebaseUser == null) {
          return LoginScreen(noticeMessage: _signOutNotice);
        }

        // Block everything until emailVerified is true.
        if (!firebaseUser.emailVerified) {
          return VerifyEmailScreen(
            onVerified: () => setState(() => _retrySeed++),
          );
        }

        return StreamBuilder<UserModel?>(
          stream: userService.watchUser(firebaseUser.uid),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: LoadingView(message: 'Loading profile...'),
              );
            }

            if (profileSnapshot.hasError) {
              return _ProfileErrorScreen(
                message: 'Could not load your user profile.',
                onRetry: () => setState(() => _retrySeed++),
              );
            }

            final user = profileSnapshot.data;
            if (user == null) {
              final isSelfSignupEmail =
                  SustEmailParser.tryParse(firebaseUser.email) != null;
              if ((kIsWeb && !devPreviewMode) || !isSelfSignupEmail) {
                return _ProfileErrorScreen(
                  message:
                      'No user profile found in Firestore.\nCreate document users/${firebaseUser.uid} with role "admin" and active: true, then tap Retry.',
                  onRetry: () => setState(() => _retrySeed++),
                );
              }
              // Verified student/teacher whose profile doc hasn't been created yet.
              return VerifyEmailScreen(
                alreadyVerified: true,
                onVerified: () => setState(() => _retrySeed++),
              );
            }

            if (!user.active) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) _signOutInactive(authService);
              });
              return const Scaffold(
                body: LoadingView(message: 'Account deactivated. Signing out...'),
              );
            }

            return Provider<UserModel>.value(
              value: user,
              child: _routeForUser(user),
            );
          },
        );
      },
    );
  }

  Widget _routeForUser(UserModel user) {
    switch (user.role) {
      case AppRoles.admin:
        if (kIsWeb) {
          return const AdminShell();
        }
        return WrongPlatformScreen(
          message: 'Use the admin website',
          email: user.email,
          role: user.role,
        );
      case AppRoles.teacher:
        if (kIsWeb && !devPreviewMode) {
          return WrongPlatformScreen(
            message: 'Use the mobile app',
            email: user.email,
            role: user.role,
          );
        }
        return AppUtils.wrapMobilePreview(const TeacherHome());
      case AppRoles.student:
      default:
        if (kIsWeb && !devPreviewMode) {
          return WrongPlatformScreen(
            message: 'Use the mobile app',
            email: user.email,
            role: user.role,
          );
        }
        return AppUtils.wrapMobilePreview(const StudentHome());
    }
  }
}

class _ProfileErrorScreen extends StatelessWidget {
  const _ProfileErrorScreen({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('University CMS'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              try {
                await context.read<AuthService>().signOut();
              } catch (_) {
                if (context.mounted) {
                  AppUtils.showErrorSnackBar(context, 'Failed to sign out.');
                }
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
        ],
      ),
      body: ErrorState(
        message: message,
        retry: onRetry,
      ),
    );
  }
}
