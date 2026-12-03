// Location: lib/features/leave/data/models/leave_model.dart

class LeaveModel {
  // Leave type constants
  static const String typeAnnual    = 'Annual Leave';
  static const String typeSick      = 'Sick Leave';
  static const String typeUnpaid    = 'Unpaid Leave';
  static const String typeMaternity = 'Maternity Leave';
  static const String typePaternity = 'Paternity Leave';

  static const List<String> leaveTypes = [
    typeAnnual,
    typeSick,
    typeUnpaid,
    typeMaternity,
    typePaternity,
  ];

  // Core fields
  final String? id;
  final String? employeeId;         // UUID
  final String  leaveType;
  final String  startDate;
  final String  endDate;
  final String? reason;
  final String  status;

  // Enriched employee fields (always populated by backend via JOIN)
  final String? employeeName;       // full name
  final String? employeeEmail;
  final String? employeePosition;
  final String? employeeRole;

  LeaveModel({
    this.id,
    this.employeeId,
    required this.leaveType,
    required this.startDate,
    required this.endDate,
    this.reason,
    required this.status,
    this.employeeName,
    this.employeeEmail,
    this.employeePosition,
    this.employeeRole,
  });

  /// Short display ID, e.g. "EMP-3F2A"
  String get shortId {
    final id = employeeId ?? '';
    final digits = id.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    return digits.length >= 4
        ? 'EMP-${digits.substring(0, 4).toUpperCase()}'
        : (digits.isNotEmpty ? 'EMP-${digits.toUpperCase()}' : 'EMP-????');
  }

  String get roleLabel {
    switch ((employeeRole ?? '').toUpperCase()) {
      case 'ADMIN':   return 'Admin';
      case 'MANAGER': return 'Manager';
      default:        return 'Staff';
    }
  }

  factory LeaveModel.fromJson(Map<String, dynamic> json) {
    // Support both flat (new enriched) and legacy nested employee object
    String? name     = json['employee_full_name']?.toString();
    String? email    = json['employee_email']?.toString();
    String? position = json['employee_position']?.toString();
    String? role     = json['employee_role']?.toString();

    // Fallback: legacy nested employee object
    if (name == null && json['employee'] is Map<String, dynamic>) {
      final emp   = json['employee'] as Map<String, dynamic>;
      final first = emp['first_name'] ?? '';
      final last  = emp['last_name']  ?? '';
      name     = '$first $last'.trim().isEmpty ? null : '$first $last'.trim();
      email    = emp['email']?.toString();
      position = emp['position']?.toString();
      role     = emp['role']?.toString();
    }

    return LeaveModel(
      id:               json['id']?.toString(),
      employeeId:       json['employee_id']?.toString(),
      leaveType:        json['leave_type']?.toString() ?? '',
      startDate:        json['start_date']?.toString() ?? '',
      endDate:          json['end_date']?.toString() ?? '',
      reason:           json['reason']?.toString(),
      status:           json['status']?.toString() ?? 'PENDING',
      employeeName:     name,
      employeeEmail:    email,
      employeePosition: position,
      employeeRole:     role,
    );
  }

  Map<String, dynamic> toJson() => {
    'leave_type': leaveType,
    'start_date': startDate,
    'end_date':   endDate,
    'reason':     reason,
  };
}
