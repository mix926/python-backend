import '../../../../core/utils/formatters.dart';

/// One attendance record (check-in/out for a day).
class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.employeeId,
    this.employeeName,
    required this.date,
    this.checkInTime,
    this.checkOutTime,
    this.status = 'PRESENT',
  });

  final int id;
  final String employeeId;
  final String? employeeName;
  final String date; // YYYY-MM-DD
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String status;

  bool get isPresent => status.toUpperCase() == 'PRESENT';
  bool get isLate => status.toUpperCase() == 'LATE';
  bool get hasCheckedIn => checkInTime != null;
  bool get hasCheckedOut => checkOutTime != null;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) =>
      AttendanceRecord(
        id: (json['id'] as num).toInt(),
        employeeId: json['employee_id'] as String,
        employeeName: json['employee_name'] as String?,
        date: json['date'] as String,
        checkInTime: Fmt.parse(json['check_in_time'] as String?),
        checkOutTime: Fmt.parse(json['check_out_time'] as String?),
        status: (json['status'] as String?) ?? 'PRESENT',
      );

  AttendanceRecord copyWith({
    DateTime? checkInTime,
    DateTime? checkOutTime,
    String? status,
  }) =>
      AttendanceRecord(
        id: id,
        employeeId: employeeId,
        employeeName: employeeName,
        date: date,
        checkInTime: checkInTime ?? this.checkInTime,
        checkOutTime: checkOutTime ?? this.checkOutTime,
        status: status ?? this.status,
      );
}

/// Monthly stats returned inside /attendance/me.
class AttendanceStats {
  const AttendanceStats({
    required this.present,
    required this.late,
    required this.absent,
    required this.totalRecords,
  });

  final int present;
  final int late;
  final int absent;
  final int totalRecords;

  factory AttendanceStats.fromJson(Map<String, dynamic> json) =>
      AttendanceStats(
        present: (json['present'] as num?)?.toInt() ?? 0,
        late: (json['late'] as num?)?.toInt() ?? 0,
        absent: (json['absent'] as num?)?.toInt() ?? 0,
        totalRecords: (json['total_records'] as num?)?.toInt() ?? 0,
      );
}

/// Enriched /attendance/me payload: profile + today + stats.
class MyAttendanceInfo {
  const MyAttendanceInfo({
    required this.employeeId,
    required this.fullName,
    required this.email,
    this.position,
    this.department,
    this.role,
    this.photoPath,
    required this.todayDate,
    this.todayCheckIn,
    this.todayCheckOut,
    this.todayStatus,
    required this.stats,
  });

  final String employeeId;
  final String fullName;
  final String email;
  final String? position;
  final String? department;
  final String? role;
  final String? photoPath;
  final String todayDate;
  final DateTime? todayCheckIn;
  final DateTime? todayCheckOut;
  final String? todayStatus;
  final AttendanceStats stats;

  bool get checkedInToday => todayCheckIn != null;
  bool get checkedOutToday => todayCheckOut != null;

  factory MyAttendanceInfo.fromJson(Map<String, dynamic> json) =>
      MyAttendanceInfo(
        employeeId: json['employee_id'] as String,
        fullName: (json['full_name'] as String?) ?? '',
        email: json['email'] as String? ?? '',
        position: json['position'] as String?,
        department: json['department'] as String?,
        role: json['role'] as String?,
        photoPath: json['photo_path'] as String?,
        todayDate: json['today_date'] as String? ?? '',
        todayCheckIn: Fmt.parse(json['today_check_in'] as String?),
        todayCheckOut: Fmt.parse(json['today_check_out'] as String?),
        todayStatus: json['today_status'] as String?,
        stats: AttendanceStats.fromJson(
          (json['stats'] as Map<String, dynamic>?) ?? {},
        ),
      );
}

/// Today's live roster row (management view).
class EmployeeTodayStatus {
  const EmployeeTodayStatus({
    required this.employeeId,
    required this.employeeName,
    this.employeeEmail,
    this.position,
    this.department,
    this.role,
    this.checkInTime,
    this.checkOutTime,
    this.todayStatus,
  });

  final String employeeId;
  final String employeeName;
  final String? employeeEmail;
  final String? position;
  final String? department;
  final String? role;
  final DateTime? checkInTime;
  final DateTime? checkOutTime;
  final String? todayStatus; // null = not checked in

  factory EmployeeTodayStatus.fromJson(Map<String, dynamic> json) =>
      EmployeeTodayStatus(
        employeeId: json['employee_id'] as String,
        employeeName: json['employee_name'] as String? ?? '',
        employeeEmail: json['employee_email'] as String?,
        position: json['position'] as String?,
        department: json['department'] as String?,
        role: json['role'] as String?,
        checkInTime: Fmt.parse(json['check_in_time'] as String?),
        checkOutTime: Fmt.parse(json['check_out_time'] as String?),
        todayStatus: json['today_status'] as String?,
      );
}

/// Today's overview payload (management).
class TodayOverview {
  const TodayOverview({
    required this.date,
    required this.totalEmployees,
    required this.present,
    required this.late,
    required this.absent,
    required this.notCheckedIn,
    required this.employees,
  });

  final String date;
  final int totalEmployees;
  final int present;
  final int late;
  final int absent;
  final int notCheckedIn;
  final List<EmployeeTodayStatus> employees;

  factory TodayOverview.fromJson(Map<String, dynamic> json) => TodayOverview(
        date: json['date'] as String? ?? '',
        totalEmployees: (json['total_employees'] as num?)?.toInt() ?? 0,
        present: (json['present'] as num?)?.toInt() ?? 0,
        late: (json['late'] as num?)?.toInt() ?? 0,
        absent: (json['absent'] as num?)?.toInt() ?? 0,
        notCheckedIn: (json['not_checked_in'] as num?)?.toInt() ?? 0,
        employees: ((json['employees'] as List?) ?? [])
            .map((e) => EmployeeTodayStatus.fromJson(
                Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}

/// Management record from /attendance/all (has employee info).
class TeamAttendanceRecord extends AttendanceRecord {
  const TeamAttendanceRecord({
    required super.id,
    required super.employeeId,
    required super.employeeName,
    required super.date,
    super.checkInTime,
    super.checkOutTime,
    super.status,
    this.employeeEmail,
    this.position,
    this.department,
    this.role,
  });

  final String? employeeEmail;
  final String? position;
  final String? department;
  final String? role;

  factory TeamAttendanceRecord.fromJson(Map<String, dynamic> json) =>
      TeamAttendanceRecord(
        id: (json['id'] as num).toInt(),
        employeeId: json['employee_id'] as String,
        employeeName: json['employee_name'] as String?,
        employeeEmail: json['employee_email'] as String?,
        position: json['position'] as String?,
        department: json['department'] as String?,
        role: json['role'] as String?,
        date: json['date'] as String,
        checkInTime: Fmt.parse(json['check_in_time'] as String?),
        checkOutTime: Fmt.parse(json['check_out_time'] as String?),
        status: (json['status'] as String?) ?? 'PRESENT',
      );
}
