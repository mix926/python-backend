class AttendanceModel {
  final int?    id;
  final String? employeeId;   // UUID string from backend (String(36))
  final String? employeeName; // full name, returned by backend via JOIN
  final String  date;
  final String? checkInTime;
  final String? checkOutTime;
  final String  status;
  final String? createdAt;

  AttendanceModel({
    this.id,
    this.employeeId,
    this.employeeName,
    required this.date,
    this.checkInTime,
    this.checkOutTime,
    required this.status,
    this.createdAt,
  });

  /// Short display ID, e.g. "EMP-3F2A"
  String get shortId {
    final id = employeeId ?? '';
    final digits = id.replaceAll(RegExp(r'[^0-9a-fA-F]'), '');
    return digits.length >= 4
        ? 'EMP-${digits.substring(0, 4).toUpperCase()}'
        : (digits.isNotEmpty ? 'EMP-${digits.toUpperCase()}' : 'EMP-????');
  }

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    return AttendanceModel(
      id:           json['id'],
      employeeId:   json['employee_id']?.toString(),
      employeeName: json['employee_name']?.toString(),
      date:         json['date']?.toString() ?? '',
      checkInTime:  json['check_in_time']?.toString(),
      checkOutTime: json['check_out_time']?.toString(),
      status:       json['status']?.toString() ?? 'PRESENT',
      createdAt:    json['created_at']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id':             id,
    'employee_id':    employeeId,
    'employee_name':  employeeName,
    'date':           date,
    'check_in_time':  checkInTime,
    'check_out_time': checkOutTime,
    'status':         status,
    'created_at':     createdAt,
  };

  AttendanceModel copyWith({
    int?    id,
    String? employeeId,
    String? employeeName,
    String? date,
    String? checkInTime,
    String? checkOutTime,
    String? status,
    String? createdAt,
  }) {
    return AttendanceModel(
      id:           id           ?? this.id,
      employeeId:   employeeId   ?? this.employeeId,
      employeeName: employeeName ?? this.employeeName,
      date:         date         ?? this.date,
      checkInTime:  checkInTime  ?? this.checkInTime,
      checkOutTime: checkOutTime ?? this.checkOutTime,
      status:       status       ?? this.status,
      createdAt:    createdAt    ?? this.createdAt,
    );
  }
}
