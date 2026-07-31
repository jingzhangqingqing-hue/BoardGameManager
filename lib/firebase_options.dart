import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase configuration for the BoardGame project.
///
/// These client identifiers are safe to ship with the app. Authorization is
/// enforced by Firebase Auth, Firestore rules, App Check, and Cloud Functions.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.linux:
      case TargetPlatform.windows:
      case TargetPlatform.fuchsia:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyDel5Rt3h06nS3Svb4BH8f9cTDT0dDww8k',
    appId: '1:291595201431:web:f13e5be1bff0fc7967f2d2',
    messagingSenderId: '291595201431',
    projectId: 'boardgame-9ae8a',
    authDomain: 'boardgame-9ae8a.firebaseapp.com',
    storageBucket: 'boardgame-9ae8a.firebasestorage.app',
    measurementId: 'G-88M3KCEPHS',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCum0vFi79rK8S0NxYQQlvbBjUXJ61dWiY',
    appId: '1:291595201431:android:aedaa7f605672fa867f2d2',
    messagingSenderId: '291595201431',
    projectId: 'boardgame-9ae8a',
    storageBucket: 'boardgame-9ae8a.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA74KcaYntseCdg6AkbWygICqmyKl3P2OI',
    appId: '1:291595201431:ios:88236bcc06c3e11d67f2d2',
    messagingSenderId: '291595201431',
    projectId: 'boardgame-9ae8a',
    storageBucket: 'boardgame-9ae8a.firebasestorage.app',
    iosBundleId: 'com.boardgameshop.boardgameShop',
  );

  static const FirebaseOptions macos = ios;
}
