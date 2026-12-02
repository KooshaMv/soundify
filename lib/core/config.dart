/// Global configuration for the Soundify client.
class AppConfig {
  AppConfig._();

  static const String apiBaseUrl = 'https://soundify.easyfound.ir/api/v1';
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const int pageSize = 20;

  // Keys used across the app.
  static const kOnboardingSeen = 'onboarding_seen';
  static const kBiometricEnabled = 'biometric_enabled';
}
