// User info + attendance stats returned by GET /api/v1/attendance/me
class AttendanceStats {
  final int present;
  final int late;
  final int absent;
  final int totalRecords;

  const AttendanceStats({
    this.present = 0,
    this.late = 0,
    this.absent = 0,
    this.totalRecords = 0,
  });

  factory AttendanceStats.fromJson(Map<String, dynamic> json) {
    return AttendanceStats(
      present: (json['present'] as num?)?.toInt() ?? 0,
      late: (json['late'] as num?)?.toInt() ?? 0,
      absent: (json['absent'] as num?)?.toInt() ?? 0,
      totalRecords: (json['total_records'] as num?)?.toInt() ?? 0,
    );
  }
}

class AttendanceUserInfo {
  final String employeeId;
  final String firstName;
  final String lastName;
  final String fullName;
  final String email;
  final String? position;
  final String? department;
  final String? phone;
  final String role;
  final String? status;
  final String? photoPath;
  final AttendanceStats stats;

  const AttendanceUserInfo({
    required this.employeeId,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    required this.email,
    required this.role,
    required this.stats,
    this.position,
    this.department,
    this.phone,
    this.status,
    this.photoPath,
  });

  String get initials {
    final f = firstName.isNotEmpty ? firstName[0] : '';
    final l = lastName.isNotEmpty ? lastName[0] : '';
    if ((f + l).isNotEmpty) return (f + l).toUpperCase();
    return email.isNotEmpty ? email[0].toUpperCase() : 'U';
  }

  /// e.g. "EMP-3F2A" for a short, readable badge
  String get shortId {
    final digits = employeeId.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    return digits.length >= 4
        ? 'EMP-${digits.substring(0, 4).toUpperCase()}'
        : 'EMP-${digits.toUpperCase()}';
  }

  String get roleLabel {
    switch (role.toUpperCase()) {
      case 'ADMIN':
        return 'Administrator';
      case 'MANAGER':
        return 'Manager';
      default:
        return 'Staff';
    }
  }

  factory AttendanceUserInfo.fromJson(Map<String, dynamic> json) {
    return AttendanceUserInfo(
      employeeId: json['employee_id']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      position: json['position']?.toString(),
      department: json['department']?.toString(),
      phone: json['phone']?.toString(),
      role: json['role']?.toString() ?? 'STAFF',
      status: json['status']?.toString(),
      photoPath: json['photo_path']?.toString(),
      stats: json['stats'] is Map<String, dynamic>
          ? AttendanceStats.fromJson(json['stats'])
          : const AttendanceStats(),
    );
  }
}
