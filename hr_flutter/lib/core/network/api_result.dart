import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import '../errors/failures.dart';

/// Lightweight Result type (no external dependency).
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure;

  R when<R>({
    required R Function(T value) success,
    required R Function(Failure f) failure,
  }) {
    return switch (this) {
      Success<T>(:final value) => success(value),
      Err<T>(:final f) => failure(f),
    };
  }

  T? get valueOrNull => switch (this) {
        Success<T>(:final value) => value,
        Err() => null,
      };
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Err<T> extends Result<T> {
  const Err(this.failure);
  final Failure failure;
}

/// Calls [block], converting any thrown exception into a [Failure].
Future<Result<T>> guard<T>(Future<T> Function() block) async {
  try {
    return Success(await block());
  } on DioException catch (e, st) {
    return Err(_dioToFailure(e, st));
  } on Failure catch (f) {
    return Err(f);
  } catch (e, st) {
    return Err(UnexpectedFailure(e.toString(), stackTrace: st));
  }
}

Failure _dioToFailure(DioException e, StackTrace st) {
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
      return NetworkFailure('Connection timed out. Please try again.', stackTrace: st);
    case DioExceptionType.connectionError:
      return NetworkFailure(
          'Cannot reach the server. Check your connection.', stackTrace: st);
    case DioExceptionType.badResponse:
      return _responseToFailure(e.response, st);
    case DioExceptionType.cancel:
      return NetworkFailure('Request was cancelled.', stackTrace: st);
    default:
      return ServerFailure(e.message ?? 'Unexpected network error',
          stackTrace: st);
  }
}

Failure _responseToFailure(Response? response, StackTrace st) {
  if (response == null) {
    return ServerFailure('Empty server response', stackTrace: st);
  }
  final data = response.data;
  String message = 'Server error';
  if (data is Map<String, dynamic>) {
    // FastAPI error shape: {"detail": "..."} (or list of validation errors)
    final detail = data['detail'];
    if (detail is String) {
      message = detail;
    } else if (detail is List) {
      final msgs = detail
          .map((e) => e is Map ? (e['msg'] as String? ?? '') : e.toString())
          .where((s) => s.isNotEmpty)
          .toList();
      if (msgs.isNotEmpty) message = msgs.join('\n');
    } else if (data['message'] is String) {
      message = data['message'] as String;
    }
  }
  switch (response.statusCode) {
    case 400:
      return ValidationFailure(message, code: 400, stackTrace: st);
    case 401:
    case 403:
      return AuthFailure(message, code: response.statusCode, stackTrace: st);
    case 422:
      return ValidationFailure(message, code: 422, stackTrace: st);
    default:
      return ServerFailure(message, code: response.statusCode, stackTrace: st);
  }
}

/// Parses API timestamps that may arrive as ISO strings.
DateTime? tryParseDate(String? raw) {
  if (raw == null || raw.isEmpty) return null;
  return DateTime.tryParse(raw);
}

/// Provider of the configured [Dio] with JWT interceptor.
final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: AppConstants.apiBaseUrl,
      connectTimeout: AppConstants.connectTimeout,
      receiveTimeout: AppConstants.receiveTimeout,
      headers: {'Accept': 'application/json'},
      validateStatus: (status) => status != null && status < 500,
    ),
  );

  return dio;
});

/// Dio variant that injects the saved bearer token into every request.
/// The token is supplied via a closure so the interceptor never
/// reads storage on the main isolate during a request.
typedef TokenProvider = String? Function();

Dio createAuthorizedDio(Dio base, TokenProvider tokenProvider) {
  base.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = tokenProvider();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ),
  );
  return base;
}
