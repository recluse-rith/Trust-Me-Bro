class AppConfig {
  AppConfig._();

  /// Real Firebase mode is now the default for the configured Android app.
  /// Run with --dart-define=USE_DEMO_DATA=true for an offline classroom demo.
  static const bool useDemoData = bool.fromEnvironment(
    'USE_DEMO_DATA',
    defaultValue: false,
  );

  /// The Android Firebase client is configured in firebase_options.dart and
  /// android/app/google-services.json. Override this only for troubleshooting.
  static const bool firebaseConfigured = bool.fromEnvironment(
    'FIREBASE_CONFIGURED',
    defaultValue: true,
  );

  /// Optional. Unauthenticated GitHub search already works at a lower limit.
  /// For production, keep tokens on a backend rather than inside a mobile app.
  static const String githubToken = String.fromEnvironment('GITHUB_TOKEN');

  /// Optional; OpenAlex requests can still be attempted without it.
  static const String openAlexApiKey = String.fromEnvironment('OPENALEX_API_KEY');

  /// Optional; EmailRep.io free key (unauthenticated API is currently disabled).
  static const String emailRepApiKey = String.fromEnvironment('EMAILREP_API_KEY');

  /// Optional. Google Knowledge Graph API key.
  static const String googleApiKey = String.fromEnvironment('GOOGLE_API_KEY');

  static const String appName = 'TrustMeBro';
  static const String subtitle = 'OSINT Investigation Management System';
  static const String packageName = 'com.trustmebro.bongbong.app';
}
