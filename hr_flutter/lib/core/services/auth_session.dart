/// The authenticated session returned by POST /api/v1/login.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.userId,
    required this.email,
    required this.role,
    required this.firstName,
    required this.lastName,
  });

  final String token;
  final String userId;
  final String email;
  final String role; // raw backend role: ADMIN | MANAGER | STAFF
  final String firstName;
  final String lastName;

  AppRole get appRole => parseRole(role);
  String get fullName => '$firstName $lastName'.trim();

  AuthSession copyWith({
    String? token,
    String? userId,
    String? email,
    String? role,
    String? firstName,
    String? lastName,
  }) =>
      AuthSession(
        token: token ?? this.token,
        userId: userId ?? this.userId,
        email: email ?? this.email,
        role: role ?? this.role,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
      );
}

/// Role enum mirroring the backend RoleEnum.
enum AppRole { admin, manager, staff }

extension AppRoleX on AppRole {
  String get apiValue => switch (this) {
        AppRole.admin => 'ADMIN',
        AppRole.manager => 'MANAGER',
        AppRole.staff => 'STAFF',
      };

  bool get isAdmin => this == AppRole.admin;
  bool get isManager => this == AppRole.manager;
  bool get isStaff => this == AppRole.staff;

  /// Managers and admins share the "management" views (approvals, team).
  bool get isManagement => this != AppRole.staff;
}

AppRole parseRole(String raw) {
  switch (raw.toUpperCase()) {
    case 'ADMIN':
      return AppRole.admin;
    case 'MANAGER':
      return AppRole.manager;
    default:
      return AppRole.staff;
  }
}
