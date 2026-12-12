import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants.dart';
import 'core/theme.dart';
import 'features/auth/auth_gate.dart';
import 'services/auth_service.dart';
import 'services/user_service.dart';

class UniversityCmsApp extends StatelessWidget {
  const UniversityCmsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<UserService>(create: (_) => UserService()),
        Provider<AuthService>(
          create: (context) => AuthService(
            userService: context.read<UserService>(),
          ),
        ),
      ],
      child: MaterialApp(
        title: AppInfo.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const AuthGate(),
      ),
    );
  }
}
