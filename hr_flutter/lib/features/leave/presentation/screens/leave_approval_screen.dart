import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/leave_providers.dart';

/// Management approval queue (pending leave requests).
class LeaveApprovalScreen extends ConsumerWidget {
  const LeaveApprovalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingLeaveProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Pending Approvals')),
      body: pending.when(
        loading: () => const ShimmerList(itemHeight: 120, itemCount: 3),
        error: (e, _) => ErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(leaveListProvider),
        ),
        data: (list) => list.isEmpty
            ? const EmptyState(
                icon: Icons.task_alt,
                title: 'Nothing to approve',
                message: 'All caught up — no pending requests.',
              )
            : RefreshIndicator(
                onRefresh: () async => ref.invalidate(leaveListProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final leave = list[i];
                    return Container(
                      padding: const EdgeInsets.all(14),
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
                              InitialsAvatar(
                                firstName: (leave.employeeFullName ?? '?')
                                    .split(' ')
                                    .first,
                                lastName: (leave.employeeFullName ?? '')
                                            .split(' ')
                                            .length >
                                        1
                                    ? (leave.employeeFullName ?? '')
                                        .split(' ')[1]
                                    : '',
                                size: 38,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      leave.employeeFullName ?? 'Unknown',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14.5),
                                    ),
                                    Text(
                                      '${leave.employeePosition ?? '—'} • ${leave.leaveType}',
                                      style: AppTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                              const StatusBadge(
                                  label: 'PENDING', color: AppColors.warning),
                            ],
                          ),
                          const SizedBox(height: 10),
                          InfoRow(
                            icon: Icons.date_range_outlined,
                            label: 'Dates',
                            value:
                                '${Fmt.date(leave.startDate)} → ${Fmt.date(leave.endDate)}',
                          ),
                          InfoRow(
                            icon: Icons.timelapse,
                            label: 'Duration',
                            value:
                                '${leave.daysRequested} ${leave.daysRequested == 1 ? 'day' : 'days'}',
                          ),
                          if (leave.reason != null)
                            InfoRow(
                              icon: Icons.notes_outlined,
                              label: 'Reason',
                              value: leave.reason ?? '—',
                            ),
                          const SizedBox(height: 10),
                          ApprovalActions(
                            onApprove: () async {
                              final err = await ref
                                  .read(leaveActionsProvider)
                                  .decide(leaveId: leave.id, approve: true);
                              _snack(context, err);
                            },
                            onReject: () async {
                              final err = await ref
                                  .read(leaveActionsProvider)
                                  .decide(leaveId: leave.id, approve: false);
                              _snack(context, err);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }

  void _snack(BuildContext context, String? err) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Decision saved'),
        backgroundColor:
            err == null ? AppColors.success : AppColors.danger,
      ),
    );
  }
}
