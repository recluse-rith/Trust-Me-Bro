class AppConfig {
  AppConfig._();

  static const bool firebaseConfigured = true;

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
