// Attendance record enriched with employee info, used by the management
// (Team Attendance) view. Returned by GET /api/v1/attendance/all.
class TeamAttendanceRecord {
  final int id;
  final String employeeId;
  final String employeeName;
  final String? employeeEmail;
  final String? position;
  final String? department;
  final String? role;
  final String date;
  final String? checkInTime;
  final String? checkOutTime;
  final String status;

  const TeamAttendanceRecord({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.date,
    required this.status,
    this.employeeEmail,
    this.position,
    this.department,
    this.role,
    this.checkInTime,
    this.checkOutTime,
  });

  String get initials {
    final parts = employeeName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return employeeName.trim().isNotEmpty
        ? employeeName.trim()[0].toUpperCase()
        : 'U';
  }

  bool matchesQuery(String query) {
    final q = query.toLowerCase().trim();
    if (q.isEmpty) return true;
    return employeeName.toLowerCase().contains(q) ||
        (employeeEmail?.toLowerCase().contains(q) ?? false) ||
        (position?.toLowerCase().contains(q) ?? false) ||
        (department?.toLowerCase().contains(q) ?? false) ||
        date.contains(q);
  }

  factory TeamAttendanceRecord.fromJson(Map<String, dynamic> json) {
    return TeamAttendanceRecord(
      id: (json['id'] as num).toInt(),
      employeeId: json['employee_id']?.toString() ?? '',
      employeeName: json['employee_name']?.toString() ?? 'Unknown',
      employeeEmail: json['employee_email']?.toString(),
      position: json['position']?.toString(),
      department: json['department']?.toString(),
      role: json['role']?.toString(),
      date: json['date']?.toString() ?? '',
      checkInTime: json['check_in_time']?.toString(),
      checkOutTime: json['check_out_time']?.toString(),
      status: json['status']?.toString() ?? 'PRESENT',
    );
  }
}
