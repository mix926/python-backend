// Real-time staff roster for today, returned by
// GET /api/v1/attendance/today-overview (ADMIN/MANAGER only).
//
// Every active employee is included, even those with no attendance record
// for today yet (their status fields are null -> "not checked in").

/// One row per active employee — their today record, or null fields if
/// they haven't checked in yet.
class EmployeeTodayStatus {
  final String employeeId;
  final String employeeName;
  final String? employeeEmail;
  final String? position;
  final String? department;
  final String? role;

  final int? attendanceId;
  final String? checkInTime;   // ISO string, null = not checked in
  final String? checkOutTime; // ISO string, null = still in / never checked in
  final String? todayStatus;  // PRESENT | LATE | ABSENT | null = not_checked_in

  const EmployeeTodayStatus({
    required this.employeeId,
    required this.employeeName,
    this.employeeEmail,
    this.position,
    this.department,
    this.role,
    this.attendanceId,
    this.checkInTime,
    this.checkOutTime,
    this.todayStatus,
  });

  bool get hasCheckedIn => attendanceId != null;
  bool get isCurrentlyIn => hasCheckedIn && checkInTime != null && checkOutTime == null;
  bool get isDoneForToday => hasCheckedIn && checkOutTime != null;
  bool get notCheckedIn => !hasCheckedIn;

  /// Short human label, e.g. 09:02
  String? get checkInShort => _timeShort(checkInTime);
  String? get checkOutShort => _timeShort(checkOutTime);

  static String? _timeShort(String? iso) {
    if (iso == null || iso.length < 16) return null;
    return '${iso.substring(11, 13)}:${iso.substring(14, 16)}';
  }

  String get initials {
    final parts = employeeName.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return employeeName.trim().isNotEmpty
        ? employeeName.trim()[0].toUpperCase()
        : 'U';
  }

  factory EmployeeTodayStatus.fromJson(Map<String, dynamic> json) {
    return EmployeeTodayStatus(
      employeeId: json['employee_id']?.toString() ?? '',
      employeeName: json['employee_name']?.toString() ?? 'Unknown',
      employeeEmail: json['employee_email']?.toString(),
      position: json['position']?.toString(),
      department: json['department']?.toString(),
      role: json['role']?.toString(),
      attendanceId: json['attendance_id'] == null
          ? null
          : (json['attendance_id'] as num).toInt(),
      checkInTime: json['check_in_time']?.toString(),
      checkOutTime: json['check_out_time']?.toString(),
      todayStatus: json['today_status']?.toString(),
    );
  }
}

/// Full response of GET /attendance/today-overview.
class TodayOverview {
  final String date;
  final int totalEmployees;
  final int present;
  final int late;
  final int absent;
  final int notCheckedIn;
  final List<EmployeeTodayStatus> employees;

  const TodayOverview({
    required this.date,
    required this.totalEmployees,
    required this.present,
    required this.late,
    required this.absent,
    required this.notCheckedIn,
    required this.employees,
  });

  /// Label for one row's live status.
  static const statusLabels = {
    'PRESENT': 'Present',
    'LATE': 'Late',
    'ABSENT': 'Absent',
  };

  factory TodayOverview.fromJson(Map<String, dynamic> json) {
    final List<dynamic> rows = json['employees'] ?? [];
    return TodayOverview(
      date: json['date']?.toString() ?? '',
      totalEmployees: (json['total_employees'] as num?)?.toInt() ?? 0,
      present: (json['present'] as num?)?.toInt() ?? 0,
      late: (json['late'] as num?)?.toInt() ?? 0,
      absent: (json['absent'] as num?)?.toInt() ?? 0,
      notCheckedIn: (json['not_checked_in'] as num?)?.toInt() ?? 0,
      employees: rows
          .map((row) =>
              EmployeeTodayStatus.fromJson(row as Map<String, dynamic>))
          .toList(),
    );
  }
}
