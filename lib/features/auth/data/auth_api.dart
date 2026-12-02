
import 'package:soundify/core/network/api_client.dart';
import 'package:soundify/features/music/data/models.dart';

/// Thin data-source over the /auth endpoints.
class AuthApi {
  final _dio = ApiClient.instance.dio;

  Future<void> register({
    required String email,
    required String username,
    required String password,
    String? displayName,
  }) async {
    await _dio.post('/auth/register', data: {
      'email': email,
      'username': username,
      'password': password,
      'display_name': ?displayName,
    });
  }

  Future<LoginResponse> login(String email, String password) async {
    final r = await _dio.post('/auth/login',
        data: {'email': email, 'password': password});
    return LoginResponse.fromJson(r.data as Map<String, dynamic>);
  }

  Future<void> requestOtp(String email) async {
    await _dio.post('/auth/otp/request', data: {'email': email});
  }

  /// Marks the account as verified. The server answers
  /// `{message, verified: true}` (no tokens), so the caller logs in next.
  Future<void> verifyOtp(String email, String code) async {
    await _dio.post('/auth/otp/verify', data: {'email': email, 'code': code});
  }

  Future<void> requestPasswordReset(String email) async {
    await _dio.post('/auth/password/reset/request', data: {'email': email});
  }

  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _dio.post('/auth/password/reset/confirm', data: {
      'email': email,
      'code': code,
      'new_password': newPassword,
    });
  }

  Future<TokenPair> refreshToken(String refresh) async {
    final r = await ApiClient.instance.plain
        .post('/auth/token/refresh', data: {'refresh': refresh});
    return TokenPair.fromJson(r.data as Map<String, dynamic>);
  }

  Future<void> logout(String? refresh) async {
    if (refresh == null) return;
    await _dio.post('/auth/logout', data: {'refresh': refresh});
  }

  Future<User> me() async {
    final r = await _dio.get('/users/me');
    return User.fromJson(r.data as Map<String, dynamic>);
  }

  Future<User> updateProfile({String? displayName, String? avatarUrl}) async {
    final r = await _dio.patch('/users/me', data: {
      'display_name': ?displayName,
      'avatar_url': ?avatarUrl,
    });
    return User.fromJson(r.data as Map<String, dynamic>);
  }
}
