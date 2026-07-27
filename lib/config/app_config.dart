/// Global app configuration.
class AppConfig {
  static const String requestedBackend = String.fromEnvironment(
    'APP_BACKEND',
    defaultValue: 'demo',
  );
  static const bool useFirebaseEmulators = bool.fromEnvironment(
    'USE_FIREBASE_EMULATORS',
  );
  static const String firebaseEmulatorHost = String.fromEnvironment(
    'FIREBASE_EMULATOR_HOST',
    defaultValue: '127.0.0.1',
  );
  static const String firebaseDemoProjectId = String.fromEnvironment(
    'FIREBASE_DEMO_PROJECT_ID',
    defaultValue: 'demo-boardgame-shop',
  );
  static const String functionsRegion = String.fromEnvironment(
    'FIREBASE_FUNCTIONS_REGION',
    defaultValue: 'asia-east1',
  );

  static bool useDemoMode = requestedBackend != 'firebase';

  static bool get firebaseRequested => requestedBackend == 'firebase';
  static bool get useFirebase => !useDemoMode;

  static void activateDemoMode() => useDemoMode = true;
  static void activateFirebaseMode() => useDemoMode = false;

  static const String demoUserId = 'demo-user-001';
  static const String demoCheckinCode = '8888';

  /// Per-person entry fee (first 2 hours) and hourly rate after that.
  static const double entryFee = 30;
  static const double hourlyFee = 20;
}
