import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:university_cms/core/theme.dart';
import 'package:university_cms/features/auth/wrong_platform_screen.dart';

void main() {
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
