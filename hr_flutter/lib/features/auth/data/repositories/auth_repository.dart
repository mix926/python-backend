import 'package:dio/dio.dart';

import '../../../../core/errors/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/services/auth_session.dart';
import '../../../../core/services/secure_storage_service.dart';
import '../../data/models/login_response.dart';

/// Authentication repository. The single place that talks to
/// /api/v1/auth endpoints and persists the session.
class AuthRepository {
  AuthRepository(this._dio, this._storage);

  final Dio _dio;
  final SecureStorageService _storage;

  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  }) async {
    return guard(() async {
      final res = await _dio.post<Map<String, dynamic>>(
        '${AppConstants.apiPrefix}/login',
        data: {'email': email, 'password': password},
      );
      if (res.statusCode != 200) {
        throw _throwFor(res);
      }
      final login = LoginResponse.fromJson(res.data!);
      final session = AuthSession(
        token: login.token,
        userId: login.user.id,
        email: login.user.email,
        role: login.user.role,
        firstName: login.user.firstName,
        lastName: login.user.lastName,
      );
      await _storage.saveSession(session);
      return session;
    });
  }

  Future<Result<AuthSession?>> restoreSession() async {
    return guard(() => _storage.readSession());
  }

  Future<Result<void>> logout() async {
    return guard(() async {
      await _storage.clearSession();
    });
  }
}

// Helper that converts a non-200 login response into a typed failure.
Failure _throwFor(Response res) {
  final data = res.data;
  var msg = 'Login failed';
  if (data is Map && data['detail'] is String) msg = data['detail'];
  if (res.statusCode == 401) return AuthFailure(msg, code: 401);
  return ServerFailure(msg, code: res.statusCode);
}
