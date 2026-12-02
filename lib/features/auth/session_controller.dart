import 'package:flutter/foundation.dart'
    show ChangeNotifier, kIsWeb, debugPrint;
import 'package:soundify/core/errors.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:soundify/core/config.dart';
import 'package:soundify/core/device_security.dart';
import 'package:soundify/features/auth/data/auth_api.dart';
import 'package:soundify/features/music/data/models.dart';

enum AuthStatus { unknown, authenticated, unauthenticated, needsVerification }

/// Holds the session: tokens (secure storage), the signed-in user and the
/// biometric unlock flag. The whole app rebuilds on every state change.
class SessionController extends ChangeNotifier {
  SessionController._();

  /// The single session object, shared by the widget tree (Provider) and
  /// the network layer (token header, refresh, forced logout).
  static final SessionController instance = SessionController._();

  final _api = AuthApi();
  // v11: encrypted keychain storage is the default on Android.
  final _storage = const FlutterSecureStorage(
      aOptions: AndroidOptions());

  AuthStatus status = AuthStatus.unknown;
  bool bootstrapped = false;
  bool onboardingSeen = false;
  User? user;
  String? _accessToken;
  String? _refreshToken;
  bool biometricEnabled = false;
  bool canUseBiometric = false;

  bool get hasToken => _accessToken != null;
  bool get isLoggedIn => status == AuthStatus.authenticated;
  String? get accessToken => _accessToken;

  /// A short Persian summary of the device security check.
  String get securityReport {
    final issues = <String>[];
    if (_deviceRooted) issues.add('دستگاه روت‌شده است');
    if (_deviceEmulator) issues.add('به‌نظر می‌رسد روی شبیه‌ساز اجرا می‌شود');
    return issues.isEmpty
        ? 'دستگاه امن است.'
        : issues.join(' • ');
  }

  bool _deviceRooted = false;
  bool _deviceEmulator = false;

  bool _bootstrapping = false;

  /// True when a previous session's tokens are kept in secure storage.
  bool hasStoredSession = false;

  /// Called once at startup: reads preferences, checks the device and
  /// restores the previous session. With biometric unlock turned on, the
  /// stored session is only restored after a successful fingerprint/face
  /// check; if that check fails the user lands on the login screen, where
  /// the biometric button can try again.
  Future<void> bootstrap() async {
    if (bootstrapped || _bootstrapping) return;
    _bootstrapping = true;
    final prefs = await SharedPreferences.getInstance();
    biometricEnabled = prefs.getBool(AppConfig.kBiometricEnabled) ?? false;
    onboardingSeen = prefs.getBool(AppConfig.kOnboardingSeen) ?? false;
    final sec = await DeviceSecurity.check();
    _deviceRooted = sec.rooted;
    _deviceEmulator = sec.emulator;
    if (!kIsWeb) {
      try {
        final localAuth = LocalAuthentication();
        canUseBiometric = await localAuth.canCheckBiometrics &&
            await localAuth.isDeviceSupported();
      } catch (_) {
        canUseBiometric = false;
      }
    }
    _accessToken = await _storage.read(key: 'access_token');
    _refreshToken = await _storage.read(key: 'refresh_token');
    hasStoredSession = _accessToken != null;

    if (!hasStoredSession) {
      status = AuthStatus.unauthenticated;
    } else if (biometricEnabled && canUseBiometric && onboardingSeen) {
      final ok = await _biometricCheck();
      status = ok ? await _restoreUser() : AuthStatus.unauthenticated;
    } else {
      status = await _restoreUser();
    }
    bootstrapped = true;
    _bootstrapping = false;
    notifyListeners();
  }

  Future<bool> _biometricCheck() async {
    try {
      return await LocalAuthentication().authenticate(
          localizedReason: 'برای ورود به ساندیفای، هویت خود را تأیید کنید');
    } catch (e) {
      debugPrint('biometric: $e');
      return false;
    }
  }

  /// Loads the user with the stored tokens; the interceptor refreshes an
  /// expired access token on the way.
  Future<AuthStatus> _restoreUser() async {
    try {
      user = await _api.me();
      return AuthStatus.authenticated;
    } catch (e) {
      debugPrint('restore session: $e');
      return AuthStatus.unauthenticated;
    }
  }

  /// Login-screen button: fingerprint/face unlocks the stored session.
  /// Returns a Persian error message, or null on success.
  Future<String?> unlockWithBiometric() async {
    _accessToken ??= await _storage.read(key: 'access_token');
    _refreshToken ??= await _storage.read(key: 'refresh_token');
    if (_accessToken == null) {
      return 'نشست ذخیره‌شده‌ای نیست؛ یک بار با رمز عبور وارد شوید.';
    }
    if (!await _biometricCheck()) return 'احراز هویت بیومتریک انجام نشد.';
    status = await _restoreUser();
    notifyListeners();
    return status == AuthStatus.authenticated
        ? null
        : 'نشست قبلی منقضی شده است؛ با رمز عبور وارد شوید.';
  }

  /// Called by the onboarding screen once it is finished.
  Future<void> setOnboardingSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConfig.kOnboardingSeen, true);
    onboardingSeen = true;
    notifyListeners();
  }

  Future<bool> tryRefreshToken() async {
    final refresh = await _storage.read(key: 'refresh_token');
    if (refresh == null) return false;
    try {
      final pair = await _api.refreshToken(refresh);
      await _saveTokens(pair);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<Result<LoginResponse>> login(String email, String password) =>
      guard(() => _api.login(email, password));

  Future<Result<void>> requestOtp(String email) =>
      guard(() => _api.requestOtp(email));

  Future<Result<void>> verifyOtp(String email, String code) =>
      guard(() => _api.verifyOtp(email, code));

  Future<Result<void>> requestPasswordReset(String email) =>
      guard(() => _api.requestPasswordReset(email));

  Future<Result<void>> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) =>
      guard(() => _api.confirmPasswordReset(
          email: email, code: code, newPassword: newPassword));

  Future<Result<void>> register({
    required String email,
    required String username,
    required String password,
    String? displayName,
  }) =>
      guard(() => _api.register(
          email: email,
          username: username,
          password: password,
          displayName: displayName));

  Future<void> applyTokens(TokenPair pair, {User? knownUser}) async {
    await _saveTokens(pair);
    hasStoredSession = true;
    // The login response has no is_verified/created_at: load the full
    // profile, and fall back to the short one only if that call fails.
    try {
      user = await _api.me();
    } catch (_) {
      if (knownUser == null) rethrow;
      user = knownUser;
    }
    status = AuthStatus.authenticated;
    notifyListeners();
  }

  Future<void> _saveTokens(TokenPair pair) async {
    _accessToken = pair.access;
    _refreshToken = pair.refresh;
    await _storage.write(key: 'access_token', value: pair.access);
    await _storage.write(key: 'refresh_token', value: pair.refresh);
  }

  /// Turning biometric login on first asks for the fingerprint/face, so
  /// it can only be enabled by the device owner. Returns an error or null.
  Future<String?> setBiometricEnabled(bool enabled) async {
    if (enabled && !await _biometricCheck()) {
      return 'احراز هویت انجام نشد؛ ورود بیومتریک فعال نشد.';
    }
    biometricEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConfig.kBiometricEnabled, enabled);
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    final refresh = _refreshToken;
    _accessToken = null;
    _refreshToken = null;
    user = null;
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
    hasStoredSession = false;
    if (refresh != null) {
      try { await _api.logout(refresh); } catch (_) {}
    }
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// Called by the network layer when refresh fails — user is ejected.
  Future<void> forceLogout() async {
    hasStoredSession = false;
    _accessToken = null;
    _refreshToken = null;
    user = null;
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'refresh_token');
    status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
