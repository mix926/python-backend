import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/payroll_providers.dart';

class PayrollDetailScreen extends ConsumerWidget {
  const PayrollDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payroll = ref.watch(payrollDetailProvider(id));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Payslip')),
      body: payroll.when(
        loading: () => const ShimmerList(itemHeight: 90, itemCount: 3),
        error: (e, _) => ErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(payrollDetailProvider(id)),
        ),
        data: (p) {
          if (p == null) {
            return const EmptyState(
              icon: Icons.receipt_outlined,
              title: 'Payslip not found',
            );
          }

          final statusColor = p.isPaid ? AppColors.success : AppColors.warning;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Header ───────────────────────────────
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.primaryDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    Text(
                      Fmt.monthYear(p.monthYear),
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 14),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      Fmt.money(p.netSalary),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'NET SALARY',
                      style: TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                          letterSpacing: 1.2),
                    ),
                    const SizedBox(height: 12),
                    StatusBadge(
                      label: p.status,
                      color: statusColor,
                      backgroundColor: Colors.white,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Earnings ─────────────────────────────
              SectionCard(
                title: 'Earnings',
                leading: const Icon(Icons.trending_up_outlined, size: 16),
                children: [
                  _amountRow('Base salary', p.baseSalary),
                  _amountRow('Bonus', p.bonus),
                ],
              ),
              const SizedBox(height: 16),

              // ── Deductions ───────────────────────────
              SectionCard(
                title: 'Deductions',
                leading: const Icon(Icons.trending_down_outlined, size: 16),
                children: [
                  _amountRow('Total deductions', p.deductions,
                      isNegative: true),
                ],
              ),
              const SizedBox(height: 16),

              // ── Summary ──────────────────────────────
              SectionCard(
                title: 'Summary',
                leading: const Icon(Icons.calculate_outlined, size: 16),
                children: [
                  _amountRow('Gross (base + bonus)',
                      p.baseSalary + p.bonus),
                  _amountRow('Total deductions', p.deductions,
                      isNegative: true),
                  const Divider(height: 20),
                  _amountRow('Net salary', p.netSalary,
                      emphasize: true),
                ],
              ),
              const SizedBox(height: 16),

              SectionCard(
                title: 'Details',
                leading: const Icon(Icons.info_outline, size: 16),
                children: [
                  InfoRow(
                      icon: Icons.tag_outlined,
                      label: 'Payslip ID',
                      value: '#${p.id}'),
                  InfoRow(
                      icon: Icons.person_outline,
                      label: 'Employee ID',
                      value: p.employeeId.substring(0, 8).toUpperCase()),
                  InfoRow(
                      icon: Icons.event_outlined,
                      label: 'Generated',
                      value: Fmt.dateTime(p.createdAt)),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _amountRow(String label, double amount,
      {bool isNegative = false, bool emphasize = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: emphasize
                  ? AppTextStyles.body.copyWith(fontWeight: FontWeight.w700)
                  : AppTextStyles.body.copyWith(color: AppColors.textSecondary),
            ),
          ),
          Text(
            isNegative ? '- ${Fmt.money(amount)}' : Fmt.money(amount),
            style: TextStyle(
              fontSize: emphasize ? 17 : 14.5,
              fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
              color: emphasize
                  ? AppColors.primary
                  : (isNegative ? AppColors.danger : AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
