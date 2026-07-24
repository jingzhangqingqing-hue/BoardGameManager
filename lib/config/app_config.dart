/// Global app configuration. Demo mode uses in-memory data when Firebase is not set up.
class AppConfig {
  static bool useDemoMode = true;

  static const String demoUserId = 'demo-user-001';
  static const String demoCheckinCode = '8888';

  /// Per-person entry fee (first 2 hours) and hourly rate after that.
  static const double entryFee = 30;
  static const double hourlyFee = 20;
}
