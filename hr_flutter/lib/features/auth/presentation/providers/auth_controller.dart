import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/auth_dio.dart';
import '../../../../core/services/auth_session.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/services/secure_storage_service.dart';
import '../../data/repositories/auth_repository.dart';

/// UI state for the auth flow.
sealed class AuthState {
  const AuthState();
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated(this.session);
  final AuthSession session;
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({this.error});
  final String? error;
}

/// Riverpod controller managing login / logout / restore.
class AuthController extends StateNotifier<AuthState> {
  AuthController(this._repo, this._sessionCtrl) : super(const AuthInitial());

  final AuthRepository _repo;
  final SessionController _sessionCtrl;

  /// Restore a persisted session at app start.
  Future<void> restore() async {
    final result = await _repo.restoreSession();
    result.when(
      success: (session) {
        if (session != null) {
          _sessionCtrl.set(session);
          state = AuthAuthenticated(session);
        } else {
          state = const AuthUnauthenticated();
        }
      },
      failure: (_) => state = const AuthUnauthenticated(),
    );
  }

  Future<void> login(String email, String password) async {
    state = const AuthLoading();
    final result = await _repo.login(email: email, password: password);
    result.when(
      success: (session) {
        _sessionCtrl.set(session);
        state = AuthAuthenticated(session);
      },
      failure: (f) => state = AuthUnauthenticated(error: f.message),
    );
  }

  Future<void> logout() async {
    await _repo.logout();
    _sessionCtrl.clear();
    state = const AuthUnauthenticated();
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(dioProvider), ref.watch(secureStorageProvider));
});

final authControllerProvider =
    StateNotifierProvider<AuthController, AuthState>((ref) {
  final controller = AuthController(
    ref.watch(authRepositoryProvider),
    ref.watch(sessionControllerProvider),
  );
  controller.restore();
  return controller;
});

/// Simple derived provider: is a session active?
final isAuthenticatedProvider = Provider<bool>(
  (ref) => ref.watch(authControllerProvider) is AuthAuthenticated,
);
