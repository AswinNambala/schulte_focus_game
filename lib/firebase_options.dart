// Firebase configuration for Schulte Focus.
// API keys are never hardcoded in source control:
// - On Android, Firebase.initializeApp() automatically reads the gitignored
//   android/app/google-services.json file.
// - Optionally pass --dart-define=FIREBASE_ANDROID_API_KEY=... for CI/CD builds.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static const String _androidApiKey =
      String.fromEnvironment('FIREBASE_ANDROID_API_KEY');

  static bool get hasExplicitApiKey => _androidApiKey.isNotEmpty;

  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are not supported for this platform.',
    );
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: _androidApiKey,
    appId: '1:2533456476:android:fc2543d687aae6fead4499',
    messagingSenderId: '2533456476',
    projectId: 'schulte-focus-2026',
    storageBucket: 'schulte-focus-2026.firebasestorage.app',
  );
}
