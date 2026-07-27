import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Compile-safe placeholder for Firebase configuration.
///
/// Running `flutterfire configure` replaces this file with project-specific
/// values. Until then, Firebase mode can also be started with the documented
/// `--dart-define` values.
class DefaultFirebaseOptions {
  static const String _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String _projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const String _messagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const String _storageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
  );
  static const String _authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
  );
  static const String _webAppId = String.fromEnvironment('FIREBASE_WEB_APP_ID');
  static const String _androidAppId = String.fromEnvironment(
    'FIREBASE_ANDROID_APP_ID',
  );
  static const String _iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  static const String _iosBundleId = String.fromEnvironment(
    'FIREBASE_IOS_BUNDLE_ID',
    defaultValue: 'com.boardgameshop.boardgameShop',
  );

  static FirebaseOptions get currentPlatform {
    _requireCommonValues();

    if (kIsWeb) {
      return FirebaseOptions(
        apiKey: _apiKey,
        appId: _required(_webAppId, 'FIREBASE_WEB_APP_ID'),
        messagingSenderId: _messagingSenderId,
        projectId: _projectId,
        authDomain: _optional(_authDomain),
        storageBucket: _optional(_storageBucket),
      );
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return FirebaseOptions(
          apiKey: _apiKey,
          appId: _required(_androidAppId, 'FIREBASE_ANDROID_APP_ID'),
          messagingSenderId: _messagingSenderId,
          projectId: _projectId,
          storageBucket: _optional(_storageBucket),
        );
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return FirebaseOptions(
          apiKey: _apiKey,
          appId: _required(_iosAppId, 'FIREBASE_IOS_APP_ID'),
          messagingSenderId: _messagingSenderId,
          projectId: _projectId,
          storageBucket: _optional(_storageBucket),
          iosBundleId: _iosBundleId,
        );
      case TargetPlatform.linux:
      case TargetPlatform.windows:
      case TargetPlatform.fuchsia:
        return FirebaseOptions(
          apiKey: _apiKey,
          appId: _required(_webAppId, 'FIREBASE_WEB_APP_ID'),
          messagingSenderId: _messagingSenderId,
          projectId: _projectId,
          authDomain: _optional(_authDomain),
          storageBucket: _optional(_storageBucket),
        );
    }
  }

  static void _requireCommonValues() {
    _required(_apiKey, 'FIREBASE_API_KEY');
    _required(_projectId, 'FIREBASE_PROJECT_ID');
    _required(_messagingSenderId, 'FIREBASE_MESSAGING_SENDER_ID');
  }

  static String _required(String value, String name) {
    if (value.isEmpty) {
      throw StateError(
        'Firebase 配置缺少 $name。请运行 flutterfire configure，'
        '或通过 --dart-define 提供配置。',
      );
    }
    return value;
  }

  static String? _optional(String value) => value.isEmpty ? null : value;
}
