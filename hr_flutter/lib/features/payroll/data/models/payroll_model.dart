import '../../../../core/utils/formatters.dart';

/// Payslip domain model.
class Payroll {
  const Payroll({
    required this.id,
    required this.employeeId,
    required this.monthYear,
    required this.baseSalary,
    required this.bonus,
    required this.deductions,
    required this.netSalary,
    required this.status,
    this.createdAt,
  });

  final int id;
  final String employeeId;
  final String monthYear; // "2026-10"
  final double baseSalary;
  final double bonus;
  final double deductions;
  final double netSalary;
  final String status; // PENDING | PAID | CANCELLED
  final DateTime? createdAt;

  bool get isPaid => status.toUpperCase() == 'PAID';

  factory Payroll.fromJson(Map<String, dynamic> json) => Payroll(
        id: (json['id'] as num).toInt(),
        employeeId: json['employee_id'] as String,
        monthYear: (json['month_year'] as String?) ?? '',
        baseSalary: (json['base_salary'] as num?)?.toDouble() ?? 0,
        bonus: (json['bonus'] as num?)?.toDouble() ?? 0,
        deductions: (json['deductions'] as num?)?.toDouble() ?? 0,
        netSalary: (json['net_salary'] as num?)?.toDouble() ?? 0,
        status: (json['status'] as String?) ?? 'PENDING',
        createdAt: Fmt.parse(json['created_at'] as String?),
      );
}
