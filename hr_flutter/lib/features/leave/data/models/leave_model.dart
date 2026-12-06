import '../../../../core/utils/formatters.dart';

/// Leave request domain model.
class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.employeeId,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    this.reason,
    required this.status,
    this.employeeFullName,
    this.employeeEmail,
    this.employeePosition,
    this.employeeRole,
    this.createdAt,
  });

  final String id;
  final String employeeId;
  final String leaveType;
  final DateTime startDate;
  final DateTime endDate;
  final String? reason;
  final String status; // PENDING | APPROVED | REJECTED
  final String? employeeFullName;
  final String? employeeEmail;
  final String? employeePosition;
  final String? employeeRole;
  final DateTime? createdAt;

  int get daysRequested =>
      endDate.difference(startDate).inDays + 1;

  bool get isPending => status.toUpperCase() == 'PENDING';

  factory LeaveRequest.fromJson(Map<String, dynamic> json) => LeaveRequest(
        id: json['id'] as String,
        employeeId: json['employee_id'] as String,
        leaveType: (json['leave_type'] as String?) ?? 'Other',
        startDate: DateTime.parse(json['start_date'] as String),
        endDate: DateTime.parse(json['end_date'] as String),
        reason: json['reason'] as String?,
        status: (json['status'] as String?) ?? 'PENDING',
        employeeFullName: json['employee_full_name'] as String?,
        employeeEmail: json['employee_email'] as String?,
        employeePosition: json['employee_position'] as String?,
        employeeRole: json['employee_role'] as String?,
        createdAt: Fmt.parse(json['created_at'] as String?),
      );
}

/// Leave counts by status (GET /leaves/stats).
class LeaveStats {
  const LeaveStats({
    required this.total,
    required this.pending,
    required this.approved,
    required this.rejected,
  });

  final int total;
  final int pending;
  final int approved;
  final int rejected;

  factory LeaveStats.fromJson(Map<String, dynamic> json) => LeaveStats(
        total: (json['total'] as num?)?.toInt() ?? 0,
        pending: (json['pending'] as num?)?.toInt() ?? 0,
        approved: (json['approved'] as num?)?.toInt() ?? 0,
        rejected: (json['rejected'] as num?)?.toInt() ?? 0,
      );
}
