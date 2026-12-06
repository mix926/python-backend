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
import '../../data/models/attendance_model.dart';
import '../providers/attendance_providers.dart';

class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(myAttendanceInfoProvider);
    final busy = ref.watch(checkInOutProvider);
    final isManagement = ref.watch(
      sessionControllerProvider.select((s) => s.role.isManagement),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: [
          if (isManagement)
            TextButton(
              onPressed: () => context.go('/attendance/team'),
              child: const Text('Team View'),
            ),
        ],
      ),
      body: info.when(
        loading: () => const ShimmerList(itemHeight: 110, itemCount: 3),
        error: (e, _) => ErrorState(
          message: e.toString(),
          onRetry: () => ref.invalidate(myAttendanceInfoProvider),
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(myAttendanceInfoProvider),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _TodayCard(data: data),
              const SizedBox(height: 20),
              _ActionButtons(busy: busy),
              const SizedBox(height: 20),
              _StatsGrid(data: data),
              const SizedBox(height: 20),
              const _HistorySection(),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Today card ───────────────────────────────────────────────────

class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.data});

  final MyAttendanceInfo data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat('EEEE, dd MMMM').format(DateTime.now()),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data.fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (data.position != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        '${data.position} • ${data.department ?? '—'}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (data.todayStatus != null)
                StatusBadge(
                  label: data.todayStatus!,
                  color: AppColors.attendanceStatus(data.todayStatus!),
                  backgroundColor: Colors.white,
                ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _timeCell('Checked in', Fmt.time(data.todayCheckIn)),
              _timeCell('Checked out', Fmt.time(data.todayCheckOut)),
              _timeCell(
                'Worked',
                Fmt.duration(data.todayCheckIn, data.todayCheckOut),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _timeCell(String label, String value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white60, fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Check-in / out buttons ───────────────────────────────────────

class _ActionButtons extends ConsumerWidget {
  const _ActionButtons({required this.busy});

  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(myAttendanceInfoProvider).valueOrNull;
    final controller = ref.read(checkInOutProvider.notifier);
    final checkedIn = info?.checkedInToday ?? false;
    final checkedOut = info?.checkedOutToday ?? false;

    Future<void> act(bool isCheckIn) async {
      final error =
          isCheckIn ? await controller.checkIn() : await controller.checkOut();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error ??
                (isCheckIn
                    ? 'Checked in at ${Fmt.time(DateTime.now())}'
                    : 'Checked out at ${Fmt.time(DateTime.now())}'),
          ),
          backgroundColor: error != null ? AppColors.danger : AppColors.success,
        ),
      );
    }

    if (busy) {
      return const SizedBox(
        height: 56,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2.5)),
      );
    }

    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: checkedIn ? AppColors.border : AppColors.success,
              foregroundColor: checkedIn ? AppColors.textHint : Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              minimumSize: const Size(0, 56),
            ),
            onPressed: checkedIn ? null : () => act(true),
            icon: Icon(Icons.login, color: checkedIn ? null : Colors.white),
            label: Text(checkedIn ? 'Checked In' : 'Check In'),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: checkedOut ? AppColors.border : AppColors.danger,
              foregroundColor: checkedOut ? AppColors.textHint : Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              minimumSize: const Size(0, 56),
            ),
            onPressed: (checkedIn && !checkedOut) ? () => act(false) : null,
            icon: Icon(Icons.logout, color: checkedOut ? null : Colors.white),
            label: Text(checkedOut ? 'Checked Out' : 'Check Out'),
          ),
        ),
      ],
    );
  }
}

// ── Monthly stats ────────────────────────────────────────────────

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.data});

  final MyAttendanceInfo data;

  @override
  Widget build(BuildContext context) {
    final stats = data.stats;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text('THIS MONTH', style: AppTextStyles.label),
        ),
        Row(
          children: [
            Expanded(
              child: StatCard(
                icon: Icons.check_circle_outline,
                value: '${stats.present}',
                label: 'Present',
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                icon: Icons.schedule_outlined,
                value: '${stats.late}',
                label: 'Late',
                color: AppColors.warning,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StatCard(
                icon: Icons.cancel_outlined,
                value: '${stats.absent}',
                label: 'Absent',
                color: AppColors.danger,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── History ─────────────────────────────────────────────────────

class _HistorySection extends ConsumerWidget {
  const _HistorySection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(myAttendanceHistoryProvider);

    return history.when(
      loading: () => const ShimmerList(itemHeight: 70, itemCount: 4),
      error: (e, _) => ErrorState(
        message: e.toString(),
        onRetry: () => ref.invalidate(myAttendanceHistoryProvider),
      ),
      data: (records) => records.isEmpty
          ? const EmptyState(
              icon: Icons.history,
              title: 'No attendance records yet',
              message: 'Your check-ins will appear here.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 10),
                  child: Text('MY HISTORY', style: AppTextStyles.label),
                ),
                ...records
                    .take(15)
                    .map((r) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _HistoryTile(record: r),
                        ))
                      ,
                if (records.length > 15)
                  Center(
                    child: Text(
                      'Showing latest 15 of ${records.length}',
                      style: AppTextStyles.caption,
                    ),
                  ),
              ],
            ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.record});

  final AttendanceRecord record;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.attendanceStatus(record.status);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.date,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14),
                ),
                const SizedBox(height: 3),
                Text(
                  'In ${Fmt.time(record.checkInTime)} • Out ${Fmt.time(record.checkOutTime)} • ${Fmt.duration(record.checkInTime, record.checkOutTime)}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          StatusBadge(label: record.status, color: color),
        ],
      ),
    );
  }
}
