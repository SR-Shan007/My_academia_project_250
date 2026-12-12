import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app.dart';
import 'core/theme.dart';
import 'core/widgets/widgets.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    runApp(const UniversityCmsApp());
  } catch (e) {
    runApp(_FirebaseInitErrorApp(message: e.toString()));
  }
}

class _FirebaseInitErrorApp extends StatelessWidget {
  const _FirebaseInitErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'My Academia',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: Scaffold(
        body: ErrorState(
          message: 'Firebase failed to initialize.\n'
              'Run `flutterfire configure --platforms=android,web` '
              'and restart the app.\n\nDetails: $message',
        ),
      ),
    );
  }
}
