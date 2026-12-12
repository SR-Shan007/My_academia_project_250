import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:university_cms/core/constants.dart';
import 'package:university_cms/core/theme.dart';
import 'package:university_cms/features/auth/login_screen.dart';
import 'package:university_cms/features/auth/verify_email_screen.dart';
import 'package:university_cms/features/auth/wrong_platform_screen.dart';

void main() {
  testWidgets('LoginScreen shows Academia Management Automation and roles', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const LoginScreen(),
      ),
    );

    expect(find.text(AppInfo.appName), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Teacher'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Sign in as Student'), findsOneWidget);

    await tester.tap(find.text('Teacher'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in as Teacher'), findsOneWidget);

    await tester.tap(find.text('Admin'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in as Admin'), findsOneWidget);
  });

  testWidgets('VerifyEmailScreen displays verification controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: VerifyEmailScreen(
          email: 'student@university.edu',
          onVerified: () {},
        ),
      ),
    );

    expect(find.text('Verify Your Email'), findsOneWidget);
    expect(find.text('student@university.edu'), findsOneWidget);
    expect(find.text("I've verified my email"), findsOneWidget);
    expect(find.text('Resend verification email'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
  });

  testWidgets('WrongPlatformScreen displays message and logout button', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const WrongPlatformScreen(
          message: 'Use the admin website',
          email: 'admin@university.edu',
          role: 'admin',
        ),
      ),
    );

    expect(find.text('Use the admin website'), findsOneWidget);
    expect(find.text('Log out'), findsOneWidget);
  });
}
