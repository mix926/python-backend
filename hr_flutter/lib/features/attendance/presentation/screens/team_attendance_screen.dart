import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/attendance_model.dart';
import '../providers/attendance_providers.dart';

/// Management view: today's live roster + full history with filters.
class TeamAttendanceScreen extends ConsumerWidget {
  const TeamAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(todayOverviewProvider);
    final records = ref.watch(teamAttendanceProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Team Attendance'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Today'),
              Tab(text: 'History'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // ── Today ──────────────────────────────────
            overview.when(
              loading: () => const ShimmerList(itemHeight: 80, itemCount: 5),
              error: (e, _) => ErrorState(
                message: e.toString(),
                onRetry: () => ref.invalidate(todayOverviewProvider),
              ),
              data: (data) => RefreshIndicator(
                onRefresh: () async => ref.invalidate(todayOverviewProvider),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            icon: Icons.people_outline,
                            value: '${data.totalEmployees}',
                            label: 'Total',
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatCard(
                            icon: Icons.check_circle_outline,
                            value: '${data.present}',
                            label: 'Present',
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatCard(
                            icon: Icons.schedule,
                            value: '${data.late}',
                            label: 'Late',
                            color: AppColors.warning,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatCard(
                            icon: Icons.help_outline,
                            value: '${data.notCheckedIn}',
                            label: 'Not in',
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    ...data.employees.map((e) => _TodayTile(employee: e)),
                  ],
                ),
              ),
            ),

            // ── History ─────────────────────────────────
            records.when(
              loading: () => const ShimmerList(itemHeight: 80, itemCount: 5),
              error: (e, _) => ErrorState(
                message: e.toString(),
                onRetry: () =>
                    ref.read(teamAttendanceProvider.notifier).load(),
              ),
              data: (list) => Column(
                children: [
                  _FilterBar(),
                  Expanded(
                    child: list.isEmpty
                        ? const EmptyState(
                            icon: Icons.event_busy,
                            title: 'No records',
                            message:
                                'Adjust the date filters and try again.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            itemCount: list.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (_, i) =>
                                _RecordTile(record: list[i]),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Today tile ───────────────────────────────────────────────────

class _TodayTile extends StatelessWidget {
  const _TodayTile({required this.employee});

  final EmployeeTodayStatus employee;

  @override
  Widget build(BuildContext context) {
    final status = employee.todayStatus;
    final color = status == null
        ? AppColors.textSecondary
        : AppColors.attendanceStatus(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          InitialsAvatar(
            firstName: employee.employeeName.split(' ').first,
            lastName: employee.employeeName.split(' ').length > 1
                ? employee.employeeName.split(' ')[1]
                : '',
            size: 38,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  employee.employeeName,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '${employee.position ?? '—'} • ${employee.department ?? '—'}',
                  style: AppTextStyles.caption,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              StatusBadge(
                label: status ?? 'NOT IN',
                color: color,
                small: true,
              ),
              const SizedBox(height: 4),
              Text(
                status == null ? '—' : Fmt.time(employee.checkInTime),
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Filter bar ───────────────────────────────────────────────────

class _FilterBar extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(teamAttendanceProvider.notifier);
    final filter = controller.filter;

    Future<void> pickDate(bool isFrom) async {
      final initial = isFrom
          ? (filter.dateFrom ?? DateTime.now())
          : (filter.dateTo ?? DateTime.now());
      final picked = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(2020),
        lastDate: DateTime.now().add(const Duration(days: 1)),
      );
      if (picked == null) return;
      await controller.setFilter(
        isFrom ? filter.copyWith(dateFrom: picked) : filter.copyWith(dateTo: picked),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              onChanged: controller.setSearch,
              decoration: const InputDecoration(
                hintText: 'Search team...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: () => pickDate(true),
            icon: const Icon(Icons.calendar_month_outlined, size: 20),
            tooltip:
                'From: ${filter.dateFromStr ?? 'any'}',
          ),
          IconButton.filledTonal(
            onPressed: () => pickDate(false),
            icon: const Icon(Icons.calendar_today_outlined, size: 20),
            tooltip: 'To: ${filter.dateToStr ?? 'any'}',
          ),
        ],
      ),
    );
  }
}

// ── Record tile ───────────────────────────────────────────────────

class _RecordTile extends StatelessWidget {
  const _RecordTile({required this.record});

  final TeamAttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.attendanceStatus(record.status);
    return Container(
      padding: const EdgeInsets.all(12),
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
              Expanded(
                child: Text(
                  record.employeeName ?? 'Unknown',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusBadge(label: record.status, color: color, small: true),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${record.date} • ${record.department ?? '—'}',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _timeChip(Icons.login, Fmt.time(record.checkInTime)),
              const SizedBox(width: 8),
              _timeChip(Icons.logout, Fmt.time(record.checkOutTime)),
              const SizedBox(width: 8),
              _timeChip(
                Icons.timelapse,
                Fmt.duration(record.checkInTime, record.checkOutTime),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timeChip(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppColors.textSecondary),
            const SizedBox(width: 4),
            Text(label, style: AppTextStyles.caption),
          ],
        ),
      );
}
