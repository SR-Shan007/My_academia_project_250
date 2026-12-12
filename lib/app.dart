import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'features/auth/auth_gate.dart';
import 'models/user_model.dart';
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
      child: const _AppRoot(),
    );
  }
}

class _AppRoot extends StatelessWidget {
  const _AppRoot();

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
    final userService = context.read<UserService>();

    final materialApp = MaterialApp(
      title: 'My Academia',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const AuthGate(),
    );

    // Provide UserModel above MaterialApp so pushed routes can read/watch it.
    return StreamBuilder<User?>(
      stream: authService.authStateChanges(),
      builder: (context, authSnap) {
        final firebaseUser = authSnap.data;
        if (firebaseUser == null) {
          return materialApp;
        }
        return StreamBuilder<UserModel?>(
          stream: userService.watchUser(firebaseUser.uid),
          builder: (context, userSnap) {
            final user = userSnap.data;
            if (user == null) {
              return materialApp;
            }
            return Provider<UserModel>.value(
              value: user,
              child: materialApp,
            );
          },
        );
      },
    );
  }
}
