import '../../../../core/utils/formatters.dart';

/// Employee domain model mapped from the backend EmployeeResponse.
class Employee {
  const Employee({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.role = 'STAFF',
    this.position,
    this.departmentId,
    this.managerId,
    this.phone,
    this.address,
    this.isActive = true,
    this.status = 'ACTIVE',
    this.photoPath,
    this.dateOfBirth,
    this.hireDate,
    this.createdAt,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String email;
  final String role;
  final String? position;
  final String? departmentId;
  final String? managerId;
  final String? phone;
  final String? address;
  final bool isActive;
  final String? status;
  final String? photoPath;
  final DateTime? dateOfBirth;
  final DateTime? hireDate;
  final DateTime? createdAt;

  String get fullName => '$firstName $lastName'.trim();

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
        id: json['id'] as String,
        firstName: (json['first_name'] as String?) ?? '',
        lastName: (json['last_name'] as String?) ?? '',
        email: (json['email'] as String?) ?? '',
        role: (json['role'] as String?) ?? 'STAFF',
        position: json['position'] as String?,
        departmentId: json['department_id'] as String?,
        managerId: json['manager_id'] as String?,
        phone: json['phone'] as String?,
        address: json['address'] as String?,
        isActive: (json['is_active'] as bool?) ?? true,
        status: json['status'] as String?,
        photoPath: json['photo_path'] as String?,
        dateOfBirth: Fmt.parse(json['date_of_birth'] as String?),
        hireDate: Fmt.parse(json['hire_date'] as String?),
        createdAt: Fmt.parse(json['created_at'] as String?),
      );

  Map<String, dynamic> toCreateJson({required String password}) => {
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'password': password,
        'role': role,
        'position': position,
        'department_id': departmentId,
        'manager_id': managerId,
        'phone': phone,
        'address': address,
        'date_of_birth': dateOfBirth?.toIso8601String(),
        'hire_date': hireDate?.toIso8601String(),
      };

  Map<String, dynamic> toUpdateJson() => {
        'first_name': firstName,
        'last_name': lastName,
        'position': position,
        'department_id': departmentId,
        'phone': phone,
      };

  Employee copyWith({
    String? firstName,
    String? lastName,
    String? email,
    String? role,
    String? position,
    String? departmentId,
    String? managerId,
    String? phone,
    String? address,
    bool? isActive,
    String? status,
  }) =>
      Employee(
        id: id,
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        email: email ?? this.email,
        role: role ?? this.role,
        position: position ?? this.position,
        departmentId: departmentId ?? this.departmentId,
        managerId: managerId ?? this.managerId,
        phone: phone ?? this.phone,
        address: address ?? this.address,
        isActive: isActive ?? this.isActive,
        status: status ?? this.status,
        photoPath: photoPath,
        dateOfBirth: dateOfBirth,
        hireDate: hireDate,
        createdAt: createdAt,
      );
}

/// Department lookup model.
class Department {
  const Department({required this.id, required this.name});

  final String id;
  final String name;

  factory Department.fromJson(Map<String, dynamic> json) =>
      Department(id: json['id'] as String, name: json['name'] as String);
}

/// Employee count stats from GET /employees/stats.
class EmployeeStats {
  const EmployeeStats({
    required this.total,
    required this.active,
    required this.inactive,
    this.byRole = const {},
  });

  final int total;
  final int active;
  final int inactive;
  final Map<String, int> byRole;

  factory EmployeeStats.fromJson(Map<String, dynamic> json) => EmployeeStats(
        total: (json['total'] as num?)?.toInt() ?? 0,
        active: (json['active'] as num?)?.toInt() ?? 0,
        inactive: (json['inactive'] as num?)?.toInt() ?? 0,
        byRole: (json['by_role'] as Map<String, dynamic>? ?? {})
            .map((k, v) => MapEntry(k, (v as num).toInt())),
      );
}
