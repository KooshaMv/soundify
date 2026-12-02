import 'package:dio/dio.dart';

import 'package:soundify/core/config.dart';
import 'package:soundify/features/auth/session_controller.dart';

/// Single Dio instance shared by every repository.
///
/// [AuthInterceptor] attaches the access token to outgoing requests and,
/// when the server answers 401, transparently refreshes the session once
/// before retrying. If refreshing fails the session is cleared and the
/// user is sent back to the welcome screen.
class ApiClient {
  ApiClient._internal() {
    dio.interceptors.add(AuthInterceptor(dio));
  }

  static final ApiClient instance = ApiClient._internal();

  /// Same configuration, no interceptors: used for the token refresh and
  /// for the single retry, so they never queue behind the interceptor that
  /// is waiting for them (which would deadlock a [QueuedInterceptor]).
  final Dio plain = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      headers: {'Accept': 'application/json'},
      validateStatus: (code) => code != null && code < 400,
    ),
  );

  final Dio dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: AppConfig.connectTimeout,
      receiveTimeout: AppConfig.receiveTimeout,
      headers: {'Accept': 'application/json'},
      // 4xx/5xx become DioExceptions: the interceptor refreshes on 401 and
      // guard() turns everything else into a typed Failure.
      validateStatus: (code) => code != null && code < 400,
    ),
  );
}

/// Attaches the access token, refreshes it on 401 and retries once.
class AuthInterceptor extends QueuedInterceptor {
  AuthInterceptor(this.dio);

  final Dio dio;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final session = SessionController.instance;
    if (session.hasToken && !options.headers.containsKey('Authorization')) {
      options.headers['Authorization'] = 'Bearer ${session.accessToken}';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final path = err.requestOptions.path;
    final isAuthCall = path.startsWith('/auth/');
    final alreadyRetried = err.requestOptions.extra['retried'] == true;
    if (err.response?.statusCode == 401 && !isAuthCall && !alreadyRetried) {
      // Only try to refresh once; a second 401 means the session is dead.
      final session = SessionController.instance;
      final refreshed = await session.tryRefreshToken();
      if (refreshed) {
        try {
          final opts = err.requestOptions;
          opts.headers['Authorization'] = 'Bearer ${session.accessToken}';
          // A queued interceptor prevents parallel refresh storms.
          opts.extra['retried'] = true;
          final clone = await ApiClient.instance.plain.fetch(opts);
          return handler.resolve(clone);
        } on DioException {
          await session.forceLogout();
        }
      } else {
        await session.forceLogout();
      }
    }
    handler.next(err);
  }
}
