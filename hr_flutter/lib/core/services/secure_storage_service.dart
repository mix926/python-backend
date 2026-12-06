import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_constants.dart';
import 'auth_session.dart';

/// Persists the auth session (JWT + basic user info) in the Keychain /
/// Keystore. Never store tokens in SharedPreferences.
class SecureStorageService {
  SecureStorageService(this._storage);

  final FlutterSecureStorage _storage;

  Future<void> saveSession(AuthSession session) async {
    await Future.wait([
      _storage.write(key: AppConstants.accessTokenKey, value: session.token),
      _storage.write(key: AppConstants.userIdKey, value: session.userId),
      _storage.write(key: AppConstants.userEmailKey, value: session.email),
      _storage.write(key: AppConstants.userRoleKey, value: session.role),
      _storage.write(
        key: AppConstants.userNameKey,
        value: '${session.firstName} ${session.lastName}',
      ),
    ]);
  }

  Future<AuthSession?> readSession() async {
    final token = await _storage.read(key: AppConstants.accessTokenKey);
    if (token == null || token.isEmpty) return null;
    final userId = await _storage.read(key: AppConstants.userIdKey) ?? '';
    final email = await _storage.read(key: AppConstants.userEmailKey) ?? '';
    final role = await _storage.read(key: AppConstants.userRoleKey) ?? 'STAFF';
    final fullName =
        await _storage.read(key: AppConstants.userNameKey) ?? ' ';
    final parts = fullName.split(' ');
    return AuthSession(
      token: token,
      userId: userId,
      email: email,
      role: role,
      firstName: parts.isNotEmpty ? parts.first : '',
      lastName: parts.length > 1 ? parts.sublist(1).join(' ') : '',
    );
  }

  Future<String?> readToken() =>
      _storage.read(key: AppConstants.accessTokenKey);

  Future<void> clearSession() async {
    await Future.wait([
      _storage.delete(key: AppConstants.accessTokenKey),
      _storage.delete(key: AppConstants.refreshTokenKey),
      _storage.delete(key: AppConstants.userIdKey),
      _storage.delete(key: AppConstants.userEmailKey),
      _storage.delete(key: AppConstants.userRoleKey),
      _storage.delete(key: AppConstants.userNameKey),
    ]);
  }
}

final secureStorageProvider = Provider<SecureStorageService>(
  (ref) => SecureStorageService(const FlutterSecureStorage()),
);
