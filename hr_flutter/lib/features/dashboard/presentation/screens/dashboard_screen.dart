import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/network/auth_dio.dart';
import '../../../../core/services/auth_session.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../attendance/data/models/attendance_model.dart';
import '../../../attendance/presentation/providers/attendance_providers.dart';
import '../../../employee/presentation/providers/employee_providers.dart';
import '../../../leave/presentation/providers/leave_providers.dart';
import '../../../notification/presentation/providers/notification_providers.dart';

/// Role-aware home dashboard.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider).session;
    final role = ref.watch(sessionControllerProvider).role;
    final info = ref.watch(myAttendanceInfoProvider);
    final leaveStats = ref.watch(leaveStatsProvider);
    final unread = ref.watch(unreadCountProvider).valueOrNull ?? 0;

    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(myAttendanceInfoProvider);
          ref.invalidate(leaveStatsProvider);
          ref.invalidate(unreadCountProvider);
          if (role.isAdmin) ref.invalidate(employeeStatsProvider);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 60, 16, 16),
          children: [
            // ── Header ───────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$greeting, ${session?.firstName ?? ''}!',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('EEEE, dd MMMM yyyy').format(DateTime.now()),
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => context.go('/profile/notifications'),
                  icon: Badge(
                    isLabelVisible: unread > 0,
                    label: Text('$unread'),
                    child: const Icon(Icons.notifications_outlined),
                  ),
                ),
                InitialsAvatar(
                  firstName: session?.firstName ?? '?',
                  lastName: session?.lastName ?? '',
                  size: 42,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Today's attendance ──────────────────────
            info.when(
              loading: () => const ShimmerList(itemHeight: 120, itemCount: 1),
              error: (e, _) => ErrorState(
                message: e.toString(),
                onRetry: () => ref.invalidate(myAttendanceInfoProvider),
              ),
              data: (data) => _TodayCard(data: data),
            ),
            const SizedBox(height: 20),

            // ── My stats ────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: _MiniStat(
                    icon: Icons.check_circle_outline,
                    color: AppColors.success,
                    label: 'Present',
                    value: '${info.valueOrNull?.stats.present ?? 0}',
                    onTap: () => context.go('/attendance'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStat(
                    icon: Icons.schedule_outlined,
                    color: AppColors.warning,
                    label: 'Late',
                    value: '${info.valueOrNull?.stats.late ?? 0}',
                    onTap: () => context.go('/attendance'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MiniStat(
                    icon: Icons.event_available_outlined,
                    color: AppColors.info,
                    label: 'Leave OK',
                    value: '${leaveStats.valueOrNull?.approved ?? 0}',
                    onTap: () => context.go('/leave'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ── Quick actions ───────────────────────────
            const Padding(
              padding: EdgeInsets.only(left: 4, bottom: 10),
              child: Text('QUICK ACTIONS', style: AppTextStyles.label),
            ),
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.login,
                    label: 'Check In',
                    onTap: () => context.go('/attendance'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.beach_access_outlined,
                    label: 'Leave',
                    onTap: () => context.go('/leave'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.receipt_long_outlined,
                    label: 'Payslips',
                    onTap: () => context.go('/payroll'),
                  ),
                ),
              ],
            ),

            // ── Management extras ───────────────────────
            if (role.isManagement) ...[
              const SizedBox(height: 24),
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 10),
                child: Text('MANAGEMENT', style: AppTextStyles.label),
              ),
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      icon: Icons.people_outline,
                      color: AppColors.primary,
                      label: 'Employees',
                      value: '${ref.watch(employeeStatsProvider).valueOrNull?.total ?? 0}',
                      onTap: () => context.go('/profile/employees'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      icon: Icons.pending_actions_outlined,
                      color: AppColors.warning,
                      label: 'Pending',
                      value: '${leaveStats.valueOrNull?.pending ?? 0}',
                      onTap: () => context.go('/leave/approvals'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MiniStat(
                      icon: Icons.groups_outlined,
                      color: AppColors.accent,
                      label: 'Team',
                      value: 'Roster',
                      onTap: () => context.go('/attendance/team'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Today card (compact dashboard version) ───────────────────────

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.data});

  final MyAttendanceInfo data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'TODAY',
            style: TextStyle(color: Colors.white60, fontSize: 11, letterSpacing: 1.2),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _cell('In', Fmt.time(data.todayCheckIn)),
              _cell('Out', Fmt.time(data.todayCheckOut)),
              _cell('Worked', Fmt.duration(data.todayCheckIn, data.todayCheckOut)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (data.todayStatus != null)
                StatusBadge(
                  label: data.todayStatus!,
                  color: AppColors.attendanceStatus(data.todayStatus!),
                  backgroundColor: Colors.white,
                )
              else
                const StatusBadge(
                  label: 'NOT CHECKED IN',
                  color: Colors.white,
                  backgroundColor: Color(0x33FFFFFF),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cell(String label, String value) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
            const SizedBox(height: 2),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      );
}

// ── Mini stat ────────────────────────────────────────────────────

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: AppTextStyles.caption, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ── Quick action ─────────────────────────────────────────────────

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: AppTextStyles.body
                  .copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
