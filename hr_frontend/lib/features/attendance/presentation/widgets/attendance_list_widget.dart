import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/team_attendance_model.dart';

class TableLikeAttendanceCard extends StatelessWidget {
  final TeamAttendanceRecord record;
  final int index;

  const TableLikeAttendanceCard({
    super.key,
    required this.record,
    required this.index,
  });

  String _formatTime(String? time) {
    if (time == null || time.isEmpty) return '--:--';
    try {
      if (time.length >= 16) {
        return '${time.substring(11, 13)}:${time.substring(14, 16)}';
      }
    } catch (_) {}
    return time;
  }

  String _calculateWorkingHours() {
    if (record.checkInTime == null || record.checkOutTime == null) {
      return '--:--';
    }

    try {
      final checkIn = DateTime.parse(record.checkInTime!);
      final checkOut = DateTime.parse(record.checkOutTime!);
      final diff = checkOut.difference(checkIn);
      final hours = diff.inHours;
      final minutes = diff.inMinutes % 60;
      return '${hours}h ${minutes}m';
    } catch (_) {
      return '--:--';
    }
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PRESENT':
        return AppColors.success;
      case 'LATE':
        return AppColors.warning;
      case 'ABSENT':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  String _displayStatus(String status) {
    switch (status.toUpperCase()) {
      case 'PRESENT':
        return '✓ Present';
      case 'LATE':
        return '⏱ Late';
      case 'ABSENT':
        return '✗ Absent';
      default:
        return '○ Not Checked In';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        border: Border.all(color: AppTheme.border(context)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          // ── Header: Employee Info ──────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                // Avatar
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primaryLight,
                  child: Text(
                    record.initials,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Name and ID
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        record.employeeName,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'ID: ${record.employeeId}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary(context),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                ),

                // Date Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.background(context),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    record.date,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ),
              ],
            ),
          ),

          Divider(height: 1, color: AppTheme.border(context)),

          // ── Department and Position row ─────────────────────────
          if ((record.department?.isNotEmpty ?? false) ||
              (record.position?.isNotEmpty ?? false))
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Row(
                children: [
                  if (record.department?.isNotEmpty ?? false) ...[
                    Icon(Icons.apartment_rounded,
                        size: 14, color: AppTheme.textSecondary(context)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        record.department!,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary(context),
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  if ((record.position?.isNotEmpty ?? false) &&
                      (record.department?.isNotEmpty ?? false))
                    const SizedBox(width: 10),
                  if (record.position?.isNotEmpty ?? false) ...[
                    Icon(Icons.badge_outlined,
                        size: 14, color: AppTheme.textSecondary(context)),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        record.position!,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary(context),
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ],
              ),
            ),

          if ((record.department?.isNotEmpty ?? false) ||
              (record.position?.isNotEmpty ?? false))
            Divider(height: 1, color: AppTheme.border(context)),

          // ── Attendance Details Grid ─────────────────────────────
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                // Row 1: Check-in and Check-out times
                Row(
                  children: [
                    Expanded(
                      child: _detailColumn(
                        context,
                        icon: Icons.login_rounded,
                        label: 'Check In',
                        value: _formatTime(record.checkInTime),
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _detailColumn(
                        context,
                        icon: Icons.logout_rounded,
                        label: 'Check Out',
                        value: _formatTime(record.checkOutTime),
                        color: AppColors.error,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _detailColumn(
                        context,
                        icon: Icons.schedule_rounded,
                        label: 'Working Hrs',
                        value: _calculateWorkingHours(),
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Row 2: Status badge and role (if available)
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color:
                              _statusColor(record.status).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color:
                                _statusColor(record.status).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              record.status.toUpperCase() == 'PRESENT'
                                  ? Icons.check_circle_rounded
                                  : record.status.toUpperCase() == 'LATE'
                                      ? Icons.schedule_rounded
                                      : Icons.cancel_rounded,
                              size: 16,
                              color: _statusColor(record.status),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _displayStatus(record.status),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _statusColor(record.status),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (record.role?.isNotEmpty ?? false) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppTheme.background(context),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppTheme.border(context),
                            ),
                          ),
                          child: Text(
                            record.role ?? 'Staff',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary(context),
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailColumn(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary(context),
          ),
        ),
      ],
    );
  }
}
