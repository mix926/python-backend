import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import '../services/auth_session.dart';
import '../services/secure_storage_service.dart';
import 'api_result.dart';

/// Authoritative in-memory session holder. Dio reads the token from here;
/// on app start it is hydrated from secure storage.
class SessionController {
  AuthSession? _session;
  AuthSession? get session => _session;
  String? get token => _session?.token;
  String? get userId => _session?.userId;
  AppRole get role => _session?.appRole ?? AppRole.staff;

  void set(AuthSession session) => _session = session;
  void clear() => _session = null;
}

final sessionControllerProvider =
    Provider<SessionController>((ref) => SessionController());

/// Hydrates the session from secure storage at startup (splash).
final sessionInitializerProvider = FutureProvider<AuthSession?>((ref) async {
  final storage = ref.read(secureStorageProvider);
  final session = await storage.readSession();
  if (session != null) {
    ref.read(sessionControllerProvider).set(session);
  }
  return session;
});

/// Authorized Dio: injects bearer token on every request.
/// Created via provider so the whole app shares one instance.
final authDioProvider = Provider<Dio>((ref) {
  final base = ref.watch(dioProvider);
  final session = ref.watch(sessionControllerProvider);
  final storage = ref.watch(secureStorageProvider);

  // Interceptor pulls the freshest token: memory first, storage fallback.
  base.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        var token = session.token;
        if (token == null) {
          token = await storage.readToken();
        }
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ),
  );
  return base;
});

/// Convenience provider exposing [AppConstants.apiPrefix] for services.
final apiPrefixProvider = Provider<String>((_) => AppConstants.apiPrefix);
