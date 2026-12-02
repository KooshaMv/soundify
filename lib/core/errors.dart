import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// A typed exception thrown for every non-2xx API response.
class ApiException implements Exception {
  ApiException(this.code, this.message, [this.details, this.errorCode]);

  /// The server's machine-readable code, e.g. `already_favorited`.
  final String? errorCode;

  /// HTTP status code (or 0 for network-level failures).
  final int code;

  /// Human-readable message (English from the server, or a Persian fallback).
  final String message;

  /// Optional machine-readable details (e.g. validator errors).
  final Map<String, dynamic>? details;

  bool get isUnauthorized => code == 401 || code == 403;

  bool get isNetworkError => code == 0;

  /// Maps a raw [Dio] error into the typed exception hierarchy.
  static ApiException fromDio(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return NetworkException();
    }
    final response = e.response;
    if (response == null) return NetworkException();
    var message = 'خطای ناشناخته از سرور';
    Map<String, dynamic>? details;
    String? errorCode;
    final data = response.data;
    if (data is Map && data['error'] is Map) {
      final err = data['error'] as Map;
      errorCode = err['code'] as String?;
      message = _persian[errorCode] ?? (err['message'] as String?) ?? message;
      details = err['details'] is Map
          ? Map<String, dynamic>.from(err['details'] as Map)
          : null;
    } else if (data is Map && data['detail'] is String) {
      message = data['detail'] as String;
    }
    return ApiException(response.statusCode ?? 0, message, details, errorCode);
  }

  /// Persian text for the server's known error codes.
  static const _persian = <String, String>{
    'invalid_credentials': 'ایمیل یا رمز عبور اشتباه است.',
    'account_not_verified': 'حساب شما هنوز تأیید نشده است.',
    'email_already_exists': 'با این ایمیل قبلاً ثبت‌نام شده است.',
    'username_already_exists': 'این نام کاربری قبلاً گرفته شده است.',
    'weak_password': 'رمز عبور ضعیف است؛ حداقل ۸ نویسه با حرف و عدد.',
    'invalid_email': 'ایمیل معتبر نیست.',
    'missing_fields': 'همه فیلدهای لازم را پر کنید.',
    'invalid_otp': 'کد تأیید اشتباه است.',
    'otp_expired': 'کد تأیید منقضی شده؛ کد جدید بگیرید.',
    'otp_attempts_exceeded': 'تعداد تلاش‌ها تمام شد؛ کد جدید بگیرید.',
    'rate_limited': 'کمی صبر کنید و دوباره تلاش کنید.',
    'not_found': 'مورد خواسته‌شده پیدا نشد.',
    'already_in_playlist': 'این آهنگ از قبل در این پلی‌لیست هست.',
    'already_favorited': 'این آهنگ از قبل در علاقه‌مندی‌ها هست.',
  };

  @override
  String toString() => 'ApiException($code): $message';
}

/// dio wraps IO errors (socket / DNS / timeouts) into this.
class NetworkException extends ApiException {
  NetworkException([String message = 'خطای شبکه؛ لطفاً اتصال اینترنت خود را بررسی کنید.'])
      : super(0, message);
}

/// Everything the UI needs to know about the outcome of an API call.
sealed class Result<T> {
  const Result();
}

class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

class Failure<T> extends Result<T> {
  const Failure(this.error);
  final ApiException error;
}

/// Runs [fn] and converts any thrown [DioException] into a typed [Failure].
Future<Result<T>> guard<T>(Future<T> Function() fn) async {
  try {
    return Success(await fn());
  } on DioException catch (e, s) {
    debugPrint('guard: $e\n$s');
    return Failure(ApiException.fromDio(e));
  } catch (e) {
    debugPrint('guard: $e');
    return Failure(ApiException(-1, e.toString()));
  }
}
