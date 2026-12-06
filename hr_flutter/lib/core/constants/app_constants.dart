/// App-wide constants: API base URLs, storage keys, and shared config.
class AppConstants {
  AppConstants._();

  // ── Backend ──────────────────────────────────────────────
  // Android emulator: host machine is 10.0.2.2. iOS sim / desktop: localhost.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8000',
  );

  static const String apiPrefix = '/api/v1';
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);

  // ── Secure storage keys ─────────────────────────────────
  static const String accessTokenKey = 'hr_access_token';
  static const String refreshTokenKey = 'hr_refresh_token';
  static const String userIdKey = 'hr_user_id';
  static const String userRoleKey = 'hr_user_role';
  static const String userEmailKey = 'hr_user_email';
  static const String userNameKey = 'hr_user_name';

  // ── Pagination ──────────────────────────────────────────
  static const int defaultPageSize = 20;
}
