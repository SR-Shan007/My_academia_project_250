import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Placeholder Firebase configuration.
/// Run `flutterfire configure --platforms=android,web` to overwrite this file
/// with your real Firebase project credentials.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform. '
          'Run `flutterfire configure` to generate them.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCPRlPzfkl_ocvPA5CAO-jOfIE5K8SLbgw',
    appId: '1:643651907526:web:d3796419550a00b3540cc7',
    messagingSenderId: '643651907526',
    projectId: 'my-academia-c15ce',
    authDomain: 'my-academia-c15ce.firebaseapp.com',
    storageBucket: 'my-academia-c15ce.firebasestorage.app',
    measurementId: 'G-0G8TJRT0WF',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyACqWzZgv76HpW2wrkoVWO3bGZDA0NvJc4',
    appId: '1:643651907526:android:a2ca28ea1e9ed3ea540cc7',
    messagingSenderId: '643651907526',
    projectId: 'my-academia-c15ce',
    storageBucket: 'my-academia-c15ce.firebasestorage.app',
  );
}
