// lib/features/attendance/presentation/attendance_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../core/rbac/auth_session.dart';
import '../../../core/rbac/permission.dart';
import '../../../core/theme/app_theme.dart';
import '../data/models/attendance_model.dart';
import '../data/models/attendance_user_info_model.dart';
import '../data/models/team_attendance_model.dart';
import '../data/models/today_overview_model.dart';
import 'add_attendance_record_page.dart';
import 'bloc/attendance_bloc.dart';
import 'bloc/attendance_event.dart';
import 'bloc/attendance_state.dart';
import 'widgets/attendance_filter_widget.dart';
import 'widgets/attendance_list_widget.dart';

class AttendanceScreen extends StatelessWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isManager = GetIt.instance<AuthSession>()
        .role
        .hasPermission(Permission.attendanceReadAll);

    return BlocProvider(
      create: (_) => GetIt.instance<AttendanceBloc>()
        ..add(isManager
            ? LoadTeamAttendanceEvent()
            : LoadAttendancesEvent()),
      child: const _AttendanceBody(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Body
// ─────────────────────────────────────────────────────────────────────────────
class _AttendanceBody extends StatefulWidget {
  const _AttendanceBody();

  @override
  State<_AttendanceBody> createState() => _AttendanceBodyState();
}

class _AttendanceBodyState extends State<_AttendanceBody> {
  /// True for ADMIN and MANAGER — they see the team view, not the personal view.
  bool get _isManager =>
      GetIt.instance<AuthSession>()
          .role
          .hasPermission(Permission.attendanceReadAll);

  /// Auto-refresh interval for the real-time roster.
  static const _rosterRefreshInterval = Duration(seconds: 30);
  Timer? _rosterTimer;

  @override
  void initState() {
    super.initState();
    if (_isManager) {
      _rosterTimer = Timer.periodic(_rosterRefreshInterval, (_) {
        if (mounted) {
          context
              .read<AttendanceBloc>()
              .add(RefreshTodayOverviewEvent());
        }
      });
    }
  }

  @override
  void dispose() {
    _rosterTimer?.cancel();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    if (_isManager) {
      context.read<AttendanceBloc>().add(LoadTeamAttendanceEvent());
    } else {
      context.read<AttendanceBloc>().add(LoadAttendancesEvent());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background(context),
      body: BlocConsumer<AttendanceBloc, AttendanceState>(
        listener: (context, state) {
          if (state is AttendanceOperationSuccessState) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Row(children: [
                const Icon(Icons.check_circle_outline,
                    color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(state.message)),
              ]),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ));
          } else if (state is AttendanceErrorState) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Row(children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(state.message)),
              ]),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
            ));
          }
        },
        builder: (context, state) {
          return SafeArea(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _onRefresh,
              child: _isManager
                  ? _buildManagerView(context, state)
                  : _buildStaffView(context, state),
            ),
          );
        },
      ),
      // FAB: only for Admin/Manager — opens the Add Attendance page
      floatingActionButton: _isManager
          ? FloatingActionButton.extended(
              heroTag: 'add_attendance',
              backgroundColor: AppColors.primary,
              elevation: 2,
              icon: const Icon(Icons.edit_calendar_rounded,
                  color: Colors.white, size: 20),
              label: const Text('Add Record',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700)),
              onPressed: () async {
                final bloc   = context.read<AttendanceBloc>();
                final saved  = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AddAttendanceRecordPage(),
                  ),
                );
                // Reload the team list if a record was saved
                if (saved == true && mounted) {
                  bloc.add(LoadTeamAttendanceEvent());
                }
              },
            )
          : null,
    );
  }

  // ══════════════════════════════════════════════════════════════
  //  STAFF VIEW  — personal check-in/out + own history
  // ══════════════════════════════════════════════════════════════
  Widget _buildStaffView(BuildContext context, AttendanceState state) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildHeader(context, isManager: false)),
        SliverToBoxAdapter(child: _buildUserInfoCard(context, state)),
        SliverToBoxAdapter(child: _buildTodayCard(context, state)),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
            child: Text(
              'MY ATTENDANCE HISTORY',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary(context),
                letterSpacing: 1.2,
              ),
            ),
          ),
        ),
        if (state is AttendanceLoadingState)
          const SliverFillRemaining(
            child: Center(
                child: CircularProgressIndicator(color: AppColors.primary)),
          )
        else if (state is AttendanceLoadedState)
          _buildHistoryList(context, state.attendances)
        else if (state is AttendanceErrorState)
          SliverFillRemaining(
              child: _buildErrorView(context, state.message))
        else
          const SliverToBoxAdapter(child: SizedBox.shrink()),
      ],
    );
  }

  // ══════════════════════════════════════════════════════════════
  //  ADMIN / MANAGER VIEW  — full team overview, no personal card
  // ══════════════════════════════════════════════════════════════
  Widget _buildManagerView(BuildContext context, AttendanceState state) {
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(child: _buildHeader(context, isManager: true)),
        ..._buildTeamContent(context, state),
      ],
    );
  }

  // Convert team state into a list of slivers
  List<Widget> _buildTeamContent(
      BuildContext context, AttendanceState state) {
    if (state is AttendanceLoadingState) {
      return [
        const SliverFillRemaining(
          child: Center(
              child: CircularProgressIndicator(color: AppColors.primary)),
        ),
      ];
    }
    if (state is TeamAttendanceLoadedState) {
      return _buildTeamSliver(context, state);
    }
    if (state is AttendanceErrorState) {
      return [
        SliverFillRemaining(child: _buildErrorView(context, state.message)),
      ];
    }
    return [const SliverToBoxAdapter(child: SizedBox.shrink())];
  }

  List<Widget> _buildTeamSliver(
      BuildContext context, TeamAttendanceLoadedState state) {
    final records = state.records;
    final overview = state.overview;

    // Summary numbers: prefer the live overview (covers the whole roster,
    // including people with no record yet), fall back to history counts.
    final totalStaff = overview?.totalEmployees ?? records.length;
    final present = overview?.present
        ?? records.where((r) => r.status.toUpperCase() == 'PRESENT').length;
    final late = overview?.late
        ?? records.where((r) => r.status.toUpperCase() == 'LATE').length;
    final absent = overview?.absent
        ?? records.where((r) => r.status.toUpperCase() == 'ABSENT').length;
    final notCheckedIn =
        overview?.notCheckedIn ?? (totalStaff - present - late - absent).clamp(0, totalStaff);

    return [
      // ── Filter Widget ───────────────────────────────────────────
      SliverToBoxAdapter(
        child: AttendanceFilterWidget(
          initialDateFrom: state.dateFrom,
          initialDateTo: state.dateTo,
          initialStatusFilter: state.statusFilter,
          initialSearchQuery: state.searchQuery,
          onApplyFilter: (dateFrom, dateTo, statusFilter, searchQuery) {
            context.read<AttendanceBloc>().add(FilterTeamAttendanceEvent(
              dateFrom: dateFrom,
              dateTo: dateTo,
              statusFilter: statusFilter,
              searchQuery: searchQuery,
            ));
          },
        ),
      ),

      // ── Live summary strip ────────────────────────────────────
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Row(
            children: [
              Expanded(
                  child: _summaryChip(context,
                      label: 'Present', value: '$present',
                      color: AppColors.success)),
              const SizedBox(width: 8),
              Expanded(
                  child: _summaryChip(context,
                      label: 'Late', value: '$late',
                      color: AppColors.warning)),
              const SizedBox(width: 8),
              Expanded(
                  child: _summaryChip(context,
                      label: 'Not In', value: '$notCheckedIn',
                      color: AppColors.textSecondary)),
              const SizedBox(width: 8),
              Expanded(
                  child: _summaryChip(context,
                      label: 'Absent', value: '$absent',
                      color: AppColors.error)),
            ],
          ),
        ),
      ),

      // ── Today's live roster ────────────────────────────────────
      if (overview != null) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
            child: Row(
              children: [
                const Icon(Icons.sensors_rounded,
                    size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'TODAY\'S LIVE ROSTER — ${overview.totalEmployees} STAFF',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textSecondary(context),
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                // Auto-refresh indicator
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.autorenew_rounded,
                        size: 12, color: AppTheme.textSecondary(context)),
                    const SizedBox(width: 3),
                    Text(
                      '30s',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) =>
                  _RosterCard(employee: overview.employees[index]),
              childCount: overview.employees.length,
            ),
          ),
        ),
      ],

      // ── Section label: history ─────────────────────────────────
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Text(
            'ALL EMPLOYEE ATTENDANCE',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary(context),
              letterSpacing: 1.2,
            ),
          ),
        ),
      ),

      // ── Records list ─────────────────────────────────────────
      if (records.isEmpty)
        SliverFillRemaining(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people_outline_rounded,
                    size: 56, color: AppTheme.textSecondary(context)),
                const SizedBox(height: 12),
                Text('No attendance records found',
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppTheme.textSecondary(context))),
              ],
            ),
          ),
        )
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(0, 0, 0, 100),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => TableLikeAttendanceCard(
                record: records[index],
                index: index,
              ),
              childCount: records.length,
            ),
          ),
        ),
    ];
  }

  Widget _summaryChip(
    BuildContext context, {
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
                color: color, fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppTheme.textSecondary(context),
              fontSize: 9,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  // ── Header ──────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context, {required bool isManager}) {
    final now = DateTime.now();
    final dayNames = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'
    ];
    final monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final title    = isManager ? 'Staff Attendance' : 'My Attendance';
    final subtitle = isManager
        ? 'Full team overview — all employees'
        : '${dayNames[now.weekday - 1]}, ${monthNames[now.month - 1]} ${now.day}, ${now.year}';
    final icon  = isManager ? Icons.groups_rounded : Icons.fingerprint_rounded;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        border: Border(
            bottom: BorderSide(color: AppTheme.border(context))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppTextStyles.titleLarge
                        .copyWith(color: AppTheme.textPrimary(context))),
                Text(subtitle, style: AppTextStyles.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── User Info Card ───────────────────────────────────────────
  Widget _buildUserInfoCard(BuildContext context, AttendanceState state) {
    AttendanceUserInfo? info;
    if (state is AttendanceLoadedState) {
      info = state.userInfo;
    }

    // Fallback to the locally stored session when the endpoint fails,
    // so the user is still clearly identified.
    final session = GetIt.instance<AuthSession>();
    final name = (info?.fullName.isNotEmpty ?? false)
        ? info!.fullName
        : (session.displayName.isNotEmpty ? session.displayName : 'Unknown User');
    final email = (info?.email.isNotEmpty ?? false) ? info!.email : (session.email ?? '—');
    final role = info?.roleLabel ?? (session.role.value == 'ADMIN'
        ? 'Administrator'
        : session.role.value == 'MANAGER'
            ? 'Manager'
            : 'Staff');

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecorationOf(context, radius: 18),
      child: Column(
        children: [
          // ── Identity row ─────────────────────────────
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  _initialsOf(name, email),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.titleMedium.copyWith(
                              color: AppTheme.textPrimary(context),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            role,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (info != null) ...[
                      Text(
                        info.shortId,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppTheme.textSecondary(context),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      email,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── Position / Department / Phone ─────────────
          if (info != null &&
              ((info.position ?? '').isNotEmpty ||
                  (info.department ?? '').isNotEmpty)) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if ((info.position ?? '').isNotEmpty)
                  Expanded(
                    child: _infoChip(
                      context,
                      icon: Icons.badge_outlined,
                      label: info.position!,
                    ),
                  ),
                if ((info.position ?? '').isNotEmpty &&
                    (info.department ?? '').isNotEmpty)
                  const SizedBox(width: 8),
                if ((info.department ?? '').isNotEmpty)
                  Expanded(
                    child: _infoChip(
                      context,
                      icon: Icons.apartment_rounded,
                      label: info.department!,
                    ),
                  ),
              ],
            ),
          ],
          if (info != null && (info.phone ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: _infoChip(
                context,
                icon: Icons.phone_outlined,
                label: info.phone!,
              ),
            ),
          ],

          // ── Monthly stats ────────────────────────────
          if (info != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.background(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _statItem(
                    context,
                    value: '${info.stats.present}',
                    label: 'Present',
                    color: AppColors.success,
                  ),
                  _verticalDivider(context),
                  _statItem(
                    context,
                    value: '${info.stats.late}',
                    label: 'Late',
                    color: AppColors.warning,
                  ),
                  _verticalDivider(context),
                  _statItem(
                    context,
                    value: '${info.stats.absent}',
                    label: 'Absent',
                    color: AppColors.error,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'This month',
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppTheme.textSecondary(context),
                  fontSize: 10,
                ),
              ),
            ),
          ] else if (state is AttendanceLoadedState) ...[
            const SizedBox(height: 10),
            Text(
              'User details unavailable',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppTheme.textSecondary(context),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoChip(BuildContext context,
      {required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.background(context),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.textSecondary(context)),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppTheme.textSecondary(context),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statItem(
    BuildContext context, {
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppTheme.textSecondary(context),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider(BuildContext context) {
    return Container(width: 1, height: 24, color: AppColors.divider);
  }

  String _initialsOf(String name, String email) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    if (name.trim().isNotEmpty) return name.trim()[0].toUpperCase();
    return email.isNotEmpty ? email[0].toUpperCase() : 'U';
  }

  // ── Today Check-in/out Card ──────────────────────────────────
  Widget _buildTodayCard(BuildContext context, AttendanceState state) {
    AttendanceModel? today;
    bool isLoading = false;

    if (state is AttendanceLoadedState) {
      today = state.todayAttendance;
    } else if (state is AttendanceLoadingState) {
      isLoading = true;
    }

    final hasCheckedIn  = today?.checkInTime  != null;
    final hasCheckedOut = today?.checkOutTime != null;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              hasCheckedOut
                  ? '✅ Completed'
                  : hasCheckedIn
                      ? '🟢 Checked In'
                      : '⚪ Not Started',
              style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _timeBox(
                label: 'Check In',
                time: today?.checkInTime != null
                    ? _formatTime(today!.checkInTime!)
                    : '--:--',
                icon: Icons.login_rounded,
              ),
              const SizedBox(width: 12),
              _timeBox(
                label: 'Check Out',
                time: today?.checkOutTime != null
                    ? _formatTime(today!.checkOutTime!)
                    : '--:--',
                icon: Icons.logout_rounded,
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (isLoading)
            const Center(child: CircularProgressIndicator(color: Colors.white))
          else
            Row(
              children: [
                if (!hasCheckedIn)
                  Expanded(
                    child: _actionButton(
                      label: 'Check In',
                      icon: Icons.login_rounded,
                      color: Colors.white,
                      textColor: AppColors.primary,
                      onTap: () => _confirmAction(
                        context,
                        title: 'Check In',
                        message: 'Confirm your attendance check-in for today?',
                        onConfirm: () =>
                            context.read<AttendanceBloc>().add(CheckInEvent()),
                      ),
                    ),
                  ),
                if (hasCheckedIn && !hasCheckedOut)
                  Expanded(
                    child: _actionButton(
                      label: 'Check Out',
                      icon: Icons.logout_rounded,
                      color: AppColors.error,
                      textColor: Colors.white,
                      onTap: () => _confirmAction(
                        context,
                        title: 'Check Out',
                        message: 'Confirm your attendance check-out for today?',
                        onConfirm: () =>
                            context.read<AttendanceBloc>().add(CheckOutEvent()),
                      ),
                    ),
                  ),
                if (hasCheckedOut)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.check_circle_outline_rounded,
                              color: Colors.white, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Attendance Complete',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _timeBox({
    required String label,
    required String time,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.white70, size: 16),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(color: Colors.white70, fontSize: 10)),
                Text(
                  time,
                  style: const TextStyle(
                    color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color, borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: textColor, size: 18),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: textColor, fontWeight: FontWeight.w700, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  // ── History List ─────────────────────────────────────────────
  Widget _buildHistoryList(BuildContext context, List<AttendanceModel> attendances) {
    if (attendances.isEmpty) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.history_outlined,
                  size: 56, color: AppTheme.textSecondary(context)),
              const SizedBox(height: 12),
              Text('No attendance records yet',
                  style: AppTextStyles.bodyMedium.copyWith(
                      color: AppTheme.textSecondary(context))),
            ],
          ),
        ),
      );
    }

    final sorted = [...attendances]
      ..sort((a, b) => b.date.compareTo(a.date));

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _AttendanceCard(record: sorted[index]),
          childCount: sorted.length,
        ),
      ),
    );
  }

  // ── Error View ───────────────────────────────────────────────
  Widget _buildErrorView(BuildContext context, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off_outlined,
              size: 56, color: AppTheme.textSecondary(context)),
          const SizedBox(height: 12),
          Text(message,
              style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            style: AppTheme.primaryButtonStyle(radius: 10),
            onPressed: () =>
                context.read<AttendanceBloc>().add(LoadAttendancesEvent()),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  // ── Confirm dialog ───────────────────────────────────────────
  void _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required VoidCallback onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: AppTextStyles.titleLarge),
        content: Text(message, style: AppTextStyles.bodyMedium),
        actionsAlignment: MainAxisAlignment.end,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: AppTheme.primaryButtonStyle(radius: 10),
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
            },
            child: Text(title),
          ),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────
  String _formatTime(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final h  = dt.hour.toString().padLeft(2, '0');
      final m  = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } catch (_) {
      return isoString.length >= 16 ? isoString.substring(11, 16) : isoString;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Attendance History Card
// ─────────────────────────────────────────────────────────────────────────────
class _AttendanceCard extends StatelessWidget {
  final AttendanceModel record;
  const _AttendanceCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(record.status);
    final statusBg    = _statusBg(record.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecorationOf(context, radius: 14),
      child: Row(
        children: [
          // Date badge
          Container(
            width: 46, height: 52,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _dayNumber(record.date),
                  style: const TextStyle(
                    color: AppColors.primary, fontSize: 18, fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  _monthAbbr(record.date),
                  style: const TextStyle(
                    color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          // Time info + employee name
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name + ID line (shows own name so it's always transparent)
                if ((record.employeeName ?? '').isNotEmpty)
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          record.employeeName!,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppTheme.background(context),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Text(
                          record.shortId,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                if ((record.employeeName ?? '').isNotEmpty)
                  const SizedBox(height: 2),
                Text(record.date,
                    style: AppTextStyles.titleMedium.copyWith(
                        color: AppTheme.textPrimary(context))),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.login_rounded,
                        size: 13, color: AppColors.success),
                    const SizedBox(width: 4),
                    Text(
                      record.checkInTime != null
                          ? _formatTime(record.checkInTime!)
                          : '--:--',
                      style: AppTextStyles.bodySmall,
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.logout_rounded,
                        size: 13, color: AppColors.error),
                    const SizedBox(width: 4),
                    Text(
                      record.checkOutTime != null
                          ? _formatTime(record.checkOutTime!)
                          : '--:--',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Status chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusBg, borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              record.status,
              style: TextStyle(
                color: statusColor, fontSize: 11, fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'PRESENT': return AppColors.success;
      case 'LATE':    return AppColors.warning;
      case 'ABSENT':  return AppColors.error;
      default:        return AppColors.textSecondary;
    }
  }

  Color _statusBg(String status) {
    switch (status.toUpperCase()) {
      case 'PRESENT': return AppColors.successLight;
      case 'LATE':    return AppColors.warningLight;
      case 'ABSENT':  return AppColors.errorLight;
      default:        return AppColors.divider;
    }
  }

  String _dayNumber(String date) {
    try { return date.split('-')[2]; } catch (_) { return '??'; }
  }

  String _monthAbbr(String date) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    try {
      final m = int.parse(date.split('-')[1]) - 1;
      return months[m];
    } catch (_) { return '---'; }
  }

  String _formatTime(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final h  = dt.hour.toString().padLeft(2, '0');
      final m  = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } catch (_) {
      return isoString.length >= 16 ? isoString.substring(11, 16) : isoString;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Team (Management) Record Card
// ─────────────────────────────────────────────────────────────────────────────
class _TeamRecordCard extends StatelessWidget {
  final TeamAttendanceRecord record;
  const _TeamRecordCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(record.status);
    final statusBg = _statusBg(record.status);

    final subtitle = [
      if ((record.position ?? '').isNotEmpty) record.position,
      if ((record.department ?? '').isNotEmpty) record.department,
    ].join(' • ');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecorationOf(context, radius: 14),
      child: Row(
        children: [
          // Employee avatar
          CircleAvatar(
            radius: 22,
            backgroundColor: AppColors.primaryLight,
            child: Text(
              record.initials,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Employee + times
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        record.employeeName,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.titleMedium.copyWith(
                          color: AppTheme.textPrimary(context),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: _roleBg(record.role),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        (record.role ?? '').toUpperCase(),
                        style: TextStyle(
                          color: _roleColor(record.role),
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppTheme.textSecondary(context),
                      fontSize: 11,
                    ),
                  ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.calendar_today_rounded,
                        size: 11,
                        color: AppTheme.textSecondary(context)),
                    const SizedBox(width: 4),
                    Text(
                      record.date,
                      style: AppTextStyles.bodySmall
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.login_rounded,
                        size: 12, color: AppColors.success),
                    const SizedBox(width: 3),
                    Text(
                      record.checkInTime != null
                          ? _formatTime(record.checkInTime!)
                          : '--:--',
                      style: AppTextStyles.bodySmall,
                    ),
                    const SizedBox(width: 10),
                    const Icon(Icons.logout_rounded,
                        size: 12, color: AppColors.error),
                    const SizedBox(width: 3),
                    Text(
                      record.checkOutTime != null
                          ? _formatTime(record.checkOutTime!)
                          : '--:--',
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Status chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              record.status,
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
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

  Color _statusBg(String status) {
    switch (status.toUpperCase()) {
      case 'PRESENT':
        return AppColors.successLight;
      case 'LATE':
        return AppColors.warningLight;
      case 'ABSENT':
        return AppColors.errorLight;
      default:
        return AppColors.divider;
    }
  }

  Color _roleColor(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':
        return AppColors.secondary;
      case 'MANAGER':
        return AppColors.primary;
      default:
        return AppColors.textSecondary;
    }
  }

  Color _roleBg(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':
        return AppColors.secondary.withValues(alpha: 0.12);
      case 'MANAGER':
        return AppColors.primaryLight;
      default:
        return AppColors.divider;
    }
  }

  String _formatTime(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } catch (_) {
      return isoString.length >= 16 ? isoString.substring(11, 16) : isoString;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Live Roster Card — one active employee, real-time today status
// ─────────────────────────────────────────────────────────────────────────────
class _RosterCard extends StatelessWidget {
  final EmployeeTodayStatus employee;
  const _RosterCard({required this.employee});

  @override
  Widget build(BuildContext context) {
    final live = _liveStatus;

    final subtitle = [
      if ((employee.position ?? '').isNotEmpty) employee.position,
      if ((employee.department ?? '').isNotEmpty) employee.department,
    ].join(' • ');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.cardDecorationOf(context, radius: 14),
      child: Row(
        children: [
          // Avatar with live-dot for people currently checked in
          Stack(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primaryLight,
                child: Text(
                  employee.initials,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              if (live == _LiveStatus.inNow || live == _LiveStatus.inLate)
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: live == _LiveStatus.inLate
                          ? AppColors.warning
                          : AppColors.success,
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: AppTheme.surface(context), width: 2),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),

          // Name + info + times
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        employee.employeeName,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.titleMedium.copyWith(
                          color: AppTheme.textPrimary(context),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if ((employee.role ?? '').isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: _roleBg(employee.role),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          employee.role!.toUpperCase(),
                          style: TextStyle(
                            color: _roleColor(employee.role),
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                  ],
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppTheme.textSecondary(context),
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.login_rounded,
                        size: 12,
                        color: employee.hasCheckedIn
                            ? AppColors.success
                            : AppTheme.textSecondary(context)),
                    const SizedBox(width: 3),
                    Text(
                      employee.checkInShort ?? '--:--',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: employee.hasCheckedIn
                            ? null
                            : AppTheme.textSecondary(context),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(Icons.logout_rounded,
                        size: 12,
                        color: employee.isDoneForToday
                            ? AppColors.error
                            : AppTheme.textSecondary(context)),
                    const SizedBox(width: 3),
                    Text(
                      employee.checkOutShort ?? '--:--',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: employee.isDoneForToday
                            ? null
                            : AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Live status chip
          _liveStatusChip(context, live),
        ],
      ),
    );
  }

  // ── Live status helpers ────────────────────────────────────────
  _LiveStatus get _liveStatus {
    if (employee.notCheckedIn) return _LiveStatus.notIn;
    switch ((employee.todayStatus ?? '').toUpperCase()) {
      case 'ABSENT':
        return _LiveStatus.absent;
      case 'LATE':
        return employee.isDoneForToday
            ? _LiveStatus.done
            : _LiveStatus.inLate;
      case 'PRESENT':
        return employee.isDoneForToday ? _LiveStatus.done : _LiveStatus.inNow;
      default:
        return _LiveStatus.notIn;
    }
  }

  Widget _liveStatusChip(BuildContext context, _LiveStatus live) {
    final (label, color, bg) = switch (live) {
      _LiveStatus.inNow   => ('In', AppColors.success, AppColors.successLight),
      _LiveStatus.inLate  => ('Late', AppColors.warning, AppColors.warningLight),
      _LiveStatus.done    => ('Done', AppColors.primary, AppColors.primaryLight),
      _LiveStatus.absent  => ('Absent', AppColors.error, AppColors.errorLight),
      _LiveStatus.notIn   => ('Not In', AppColors.textSecondary, AppColors.divider),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        label,
        style: TextStyle(
          color: color, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }

  Color _roleColor(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':
        return AppColors.secondary;
      case 'MANAGER':
        return AppColors.primary;
      default:
        return AppColors.textSecondary;
    }
  }

  Color _roleBg(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':
        return AppColors.secondary.withValues(alpha: 0.12);
      case 'MANAGER':
        return AppColors.primaryLight;
      default:
        return AppColors.divider;
    }
  }
}

enum _LiveStatus { inNow, inLate, done, absent, notIn }
