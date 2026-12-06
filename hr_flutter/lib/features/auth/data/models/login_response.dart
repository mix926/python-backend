/// Parsed response of POST /api/v1/login.
class LoginResponse {
  const LoginResponse({
    required this.token,
    required this.user,
  });

  final String token;
  final LoginUser user;

  factory LoginResponse.fromJson(Map<String, dynamic> json) =>
      LoginResponse(
        token: json['access_token'] as String,
        user: LoginUser.fromJson(json['user'] as Map<String, dynamic>),
      );
}

class LoginUser {
  const LoginUser({
    required this.id,
    required this.email,
    required this.role,
    required this.firstName,
    required this.lastName,
  });

  final String id;
  final String email;
  final String role;
  final String firstName;
  final String lastName;

  factory LoginUser.fromJson(Map<String, dynamic> json) => LoginUser(
        id: json['id'] as String,
        email: json['email'] as String,
        role: (json['role'] as String?) ?? 'STAFF',
        firstName: (json['first_name'] as String?) ?? '',
        lastName: (json['last_name'] as String?) ?? '',
      );
}
