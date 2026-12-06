import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/payroll_providers.dart';

class PayrollListScreen extends ConsumerWidget {
  const PayrollListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final payrolls = ref.watch(payrollListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Payroll')),
      body: payrolls.when(
        loading: () => const ShimmerList(itemHeight: 92, itemCount: 4),
        error: (e, _) => ErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(payrollListProvider),
        ),
        data: (list) {
          // The backend already scopes: staff sees own, management sees all.
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.payments_outlined,
              title: 'No payslips yet',
              message: 'Your salary records will appear here.',
            );
          }

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(payrollListProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) {
                final p = list[i];
                return _PayslipCard(payroll: p);
              },
            ),
          );
        },
      ),
    );
  }
}

class _PayslipCard extends StatelessWidget {
  const _PayslipCard({required this.payroll});

  final Payroll payroll;

  @override
  Widget build(BuildContext context) {
    final color = payroll.isPaid ? AppColors.success : AppColors.warning;
    return InkWell(
      onTap: () => context.go('/payroll/detail/${payroll.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.receipt_long_outlined,
                      size: 20, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    Fmt.monthYear(payroll.monthYear),
                    style: const TextStyle(
                        fontSize: 15.5, fontWeight: FontWeight.w600),
                  ),
                ),
                StatusBadge(label: payroll.status, color: color),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Net salary', style: AppTextStyles.caption),
                Text(
                  Fmt.money(payroll.netSalary),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Base ${Fmt.money(payroll.baseSalary)} • Bonus ${Fmt.money(payroll.bonus)}',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    );
  }
}
