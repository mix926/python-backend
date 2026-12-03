// lib/features/leave/presentation/leave_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../../../core/rbac/auth_session.dart';
import '../../../core/rbac/permission.dart';
import '../../../core/theme/app_theme.dart';
import '../data/models/leave_model.dart';
import 'bloc/leave_bloc.dart';
import 'bloc/leave_event.dart';
import 'bloc/leave_state.dart';

class LeaveScreen extends StatelessWidget {
  const LeaveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => GetIt.instance<LeaveBloc>()..add(LoadLeavesEvent()),
      child: const _LeaveScreenBody(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Body — stateful for tab, filter, search state
// ─────────────────────────────────────────────────────────────────────────────
class _LeaveScreenBody extends StatefulWidget {
  const _LeaveScreenBody();

  @override
  State<_LeaveScreenBody> createState() => _LeaveScreenBodyState();
}

class _LeaveScreenBodyState extends State<_LeaveScreenBody> {
  int    _tab          = 0; // 0 = My Leaves, 1 = Team Leaves (Admin/Manager)
  String _filterStatus = 'ALL';
  String _searchQuery  = '';
  final  _searchCtrl   = TextEditingController();

  bool get _canViewTeam =>
      GetIt.instance<AuthSession>()
          .role
          .hasPermission(Permission.leaveReadAll);

  void _onTabChanged(int i) {
    setState(() { _tab = i; _filterStatus = 'ALL'; _searchQuery = ''; _searchCtrl.clear(); });
    context.read<LeaveBloc>().add(LoadLeavesEvent());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background(context),
      body: BlocConsumer<LeaveBloc, LeaveState>(
        listener: (context, state) {
          if (state is LeaveOperationSuccessState) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Row(children: [
                const Icon(Icons.check_circle_outline, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(state.message)),
              ]),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ));
          } else if (state is LeaveErrorState) {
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildHeader(context),
                if (_canViewTeam) _buildViewTabs(context),
                _buildSearchBar(context),
                _buildFilterBar(context),
                Expanded(child: _buildContent(context, state)),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'submit_leave',
        onPressed: () => _showSubmitForm(context),
        backgroundColor: AppColors.primary,
        elevation: 2,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text('Request Leave',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  // ── Header ─────────────────────────────────────────────────────
  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: BoxDecoration(
        color: AppTheme.surface(context),
        border: Border(bottom: BorderSide(color: AppTheme.border(context))),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.beach_access_rounded,
                color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _tab == 1 ? 'Team Leave Requests' : 'My Leave Requests',
                  style: AppTextStyles.titleLarge.copyWith(
                      color: AppTheme.textPrimary(context)),
                ),
                Text(
                  _tab == 1
                      ? 'Monitor and approve all staff leave'
                      : 'View and manage your leave requests',
                  style: AppTextStyles.bodySmall.copyWith(
                      color: AppTheme.textSecondary(context)),
                ),
              ],
            ),
          ),
          // Refresh
          IconButton(
            icon: Icon(Icons.refresh_rounded,
                color: AppTheme.textSecondary(context)),
            onPressed: () => context.read<LeaveBloc>().add(LoadLeavesEvent()),
          ),
        ],
      ),
    );
  }

  // ── View Tabs (RBAC) ───────────────────────────────────────────
  Widget _buildViewTabs(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.background(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Expanded(child: _tabBtn(context, 0, Icons.person_outline_rounded, 'My Leaves')),
          Expanded(child: _tabBtn(context, 1, Icons.groups_rounded,         'Team Leaves')),
        ],
      ),
    );
  }

  Widget _tabBtn(BuildContext context, int idx, IconData icon, String label) {
    final sel = _tab == idx;
    return GestureDetector(
      onTap: () => _onTabChanged(idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: sel ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15,
                color: sel ? Colors.white : AppTheme.textSecondary(context)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: sel ? Colors.white : AppTheme.textSecondary(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Search bar ─────────────────────────────────────────────────
  Widget _buildSearchBar(BuildContext context) {
    return Container(
      color: AppTheme.surface(context),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: TextField(
        controller: _searchCtrl,
        style: TextStyle(color: AppTheme.textPrimary(context)),
        decoration: InputDecoration(
          hintText: _tab == 1
              ? 'Search by name, ID, type, status…'
              : 'Search by leave type or status…',
          hintStyle: AppTextStyles.bodySmall
              .copyWith(color: AppTheme.textSecondary(context)),
          prefixIcon: Icon(Icons.search_rounded,
              size: 18, color: AppTheme.textSecondary(context)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear_rounded,
                      size: 18, color: AppTheme.textSecondary(context)),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              : null,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          filled: true,
          fillColor: AppTheme.background(context),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppTheme.border(context))),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: AppTheme.border(context))),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: AppColors.primary)),
        ),
        onChanged: (v) => setState(() => _searchQuery = v),
      ),
    );
  }

  // ── Status filter chips ────────────────────────────────────────
  Widget _buildFilterBar(BuildContext context) {
    const filters = ['ALL', 'PENDING', 'APPROVED', 'REJECTED'];
    return Container(
      color: AppTheme.surface(context),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((f) {
            final sel = _filterStatus == f;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(f),
                selected: sel,
                onSelected: (_) => setState(() => _filterStatus = f),
                backgroundColor: AppTheme.background(context),
                selectedColor: AppColors.primaryLight,
                checkmarkColor: AppColors.primary,
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                  color: sel ? AppColors.primary : AppTheme.textSecondary(context),
                ),
                side: BorderSide(color: sel ? AppColors.primary : AppTheme.border(context)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Content ────────────────────────────────────────────────────
  Widget _buildContent(BuildContext context, LeaveState state) {
    if (state is LeaveLoadingState) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (state is LeaveErrorState) {
      return _buildError(context, state.message);
    }

    List<LeaveModel> leaves = [];
    if (state is LeaveLoadedState) leaves = state.leaves;
    if (state is LeaveOperationSuccessState) {
      final prev = context.read<LeaveBloc>().state;
      if (prev is LeaveLoadedState) leaves = prev.leaves;
    }

    return _buildList(context, leaves);
  }

  // ── Filtered list ──────────────────────────────────────────────
  Widget _buildList(BuildContext context, List<LeaveModel> all) {
    // Tab 0 = own leaves only; Tab 1 = all (backend already filters by role)
    // Backend returns correct scope; we just filter locally for status/search.
    final statusFiltered = _filterStatus == 'ALL'
        ? all
        : all.where((l) => l.status.toUpperCase() == _filterStatus).toList();

    final q = _searchQuery.toLowerCase().trim();
    final filtered = q.isEmpty
        ? statusFiltered
        : statusFiltered.where((l) {
            return l.leaveType.toLowerCase().contains(q) ||
                l.status.toLowerCase().contains(q) ||
                (l.employeeName ?? '').toLowerCase().contains(q) ||
                (l.shortId).toLowerCase().contains(q) ||
                (l.employeePosition ?? '').toLowerCase().contains(q);
          }).toList();

    if (filtered.isEmpty) {
      return RefreshIndicator(
        onRefresh: () async => context.read<LeaveBloc>().add(LoadLeavesEvent()),
        color: AppColors.primary,
        child: ListView(
          children: [
            const SizedBox(height: 100),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                        color: AppColors.primaryLight, shape: BoxShape.circle),
                    child: const Icon(Icons.beach_access_rounded,
                        size: 40, color: AppColors.primary),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    all.isEmpty ? 'No leave requests yet' : 'No results match your filter',
                    style: AppTextStyles.titleMedium
                        .copyWith(color: AppTheme.textPrimary(context)),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    all.isEmpty ? 'Tap + to submit a new request' : 'Try a different search or filter',
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppTheme.textSecondary(context)),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => context.read<LeaveBloc>().add(LoadLeavesEvent()),
      color: AppColors.primary,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
        itemCount: filtered.length,
        itemBuilder: (_, i) => _LeaveCard(
          leave:     filtered[i],
          isTeamView: _tab == 1,
          canAct:    (_canViewTeam) && filtered[i].status.toUpperCase() == 'PENDING',
          onApprove: () => context.read<LeaveBloc>()
              .add(UpdateLeaveStatusEvent(filtered[i].id!, 'APPROVED')),
          onReject:  () => context.read<LeaveBloc>()
              .add(UpdateLeaveStatusEvent(filtered[i].id!, 'REJECTED')),
        ),
      ),
    );
  }

  // ── Error ───────────────────────────────────────────────────────
  Widget _buildError(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                  color: AppColors.errorLight, shape: BoxShape.circle),
              child: const Icon(Icons.wifi_off_rounded,
                  size: 40, color: AppColors.error),
            ),
            const SizedBox(height: 16),
            Text(message,
                style: AppTextStyles.bodyMedium, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: AppTheme.primaryButtonStyle(),
              onPressed: () => context.read<LeaveBloc>().add(LoadLeavesEvent()),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSubmitForm(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<LeaveBloc>(),
        child: const _LeaveFormSheet(),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Leave Card
// ─────────────────────────────────────────────────────────────────────────────
class _LeaveCard extends StatelessWidget {
  final LeaveModel leave;
  final bool       isTeamView; // show employee identity block?
  final bool       canAct;     // show Approve/Reject buttons?
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _LeaveCard({
    required this.leave,
    required this.isTeamView,
    required this.canAct,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(leave.status);
    final statusBg    = _statusBg(leave.status);
    final statusIcon  = _statusIcon(leave.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: AppTheme.cardDecorationOf(context, radius: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top row: type icon + leave type + status chip ─
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.beach_access_rounded,
                      size: 16, color: AppColors.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(leave.leaveType,
                      style: AppTextStyles.titleMedium.copyWith(
                          color: AppTheme.textPrimary(context))),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(20)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 12, color: statusColor),
                      const SizedBox(width: 4),
                      Text(leave.status,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(height: 1, color: AppTheme.border(context)),
            const SizedBox(height: 10),

            // ── Employee identity block (always visible) ──────
            _EmployeeIdBlock(leave: leave),
            const SizedBox(height: 10),
            Divider(height: 1, color: AppTheme.border(context)),
            const SizedBox(height: 10),

            // ── Dates ─────────────────────────────────────────
            Row(
              children: [
                _chip(context, Icons.calendar_today_outlined, _fmt(leave.startDate)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward_rounded,
                      size: 14, color: AppTheme.textSecondary(context)),
                ),
                _chip(context, Icons.event_outlined, _fmt(leave.endDate)),
              ],
            ),

            // ── Reason ────────────────────────────────────────
            if ((leave.reason ?? '').isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.notes_rounded,
                      size: 14, color: AppTheme.textSecondary(context)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(leave.reason!,
                        style: AppTextStyles.bodySmall.copyWith(
                            color: AppTheme.textSecondary(context)),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ],

            // ── Approve / Reject (Admin/Manager, PENDING) ─────
            if (canAct) ...[
              const SizedBox(height: 12),
              Divider(height: 1, color: AppTheme.border(context)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: onReject,
                      icon: const Icon(Icons.cancel_outlined, size: 16),
                      label: const Text('Reject',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onPressed: onApprove,
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Approve',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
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

  Widget _chip(BuildContext context, IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppTheme.textSecondary(context)),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.bodySmall),
      ],
    );
  }

  Color _statusColor(String s) {
    switch (s.toUpperCase()) {
      case 'APPROVED': return AppColors.success;
      case 'REJECTED': return AppColors.error;
      default:         return AppColors.warning;
    }
  }

  Color _statusBg(String s) {
    switch (s.toUpperCase()) {
      case 'APPROVED': return AppColors.successLight;
      case 'REJECTED': return AppColors.errorLight;
      default:         return AppColors.warningLight;
    }
  }

  IconData _statusIcon(String s) {
    switch (s.toUpperCase()) {
      case 'APPROVED': return Icons.check_circle_rounded;
      case 'REJECTED': return Icons.cancel_rounded;
      default:         return Icons.hourglass_empty_rounded;
    }
  }

  String _fmt(String raw) {
    try {
      final dt = DateTime.parse(raw);
      return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
    } catch (_) { return raw; }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Employee Identity Block  — shown on every leave card for full transparency
// ─────────────────────────────────────────────────────────────────────────────
class _EmployeeIdBlock extends StatelessWidget {
  final LeaveModel leave;
  const _EmployeeIdBlock({required this.leave});

  @override
  Widget build(BuildContext context) {
    final name     = (leave.employeeName ?? '').isNotEmpty
        ? leave.employeeName!
        : 'Unknown Employee';
    final initials = _initials(name);
    final roleColor = _roleColor(leave.employeeRole);
    final roleBg    = _roleBg(leave.employeeRole);

    return Row(
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.primaryLight,
          child: Text(initials,
              style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 13)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(name,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodyMedium.copyWith(
                            color: AppTheme.textPrimary(context),
                            fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                        color: roleBg,
                        borderRadius: BorderRadius.circular(20)),
                    child: Text(leave.roleLabel,
                        style: TextStyle(
                            color: roleColor,
                            fontSize: 9,
                            fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 7, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppTheme.background(context),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Text(
                      leave.shortId,
                      style: TextStyle(
                        color: AppTheme.textSecondary(context),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  if ((leave.employeePosition ?? '').isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        leave.employeePosition!,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                            color: AppTheme.textSecondary(context)),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'U';
  }

  Color _roleColor(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':   return const Color(0xFF7C3AED); // purple
      case 'MANAGER': return AppColors.primary;
      default:        return AppColors.textSecondary;
    }
  }

  Color _roleBg(String? role) {
    switch ((role ?? '').toUpperCase()) {
      case 'ADMIN':   return const Color(0xFFF3E8FF);
      case 'MANAGER': return AppColors.primaryLight;
      default:        return AppColors.divider;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  Leave Request Form (Bottom Sheet)
// ─────────────────────────────────────────────────────────────────────────────
class _LeaveFormSheet extends StatefulWidget {
  const _LeaveFormSheet();

  @override
  State<_LeaveFormSheet> createState() => _LeaveFormSheetState();
}

class _LeaveFormSheetState extends State<_LeaveFormSheet> {
  final _formKey = GlobalKey<FormState>();

  String    _leaveType = 'Annual Leave';
  DateTime? _startDate;
  DateTime? _endDate;
  final _reasonCtrl = TextEditingController();

  static const List<String> _leaveTypes = [
    'Annual Leave', 'Sick Leave', 'Maternity Leave',
    'Paternity Leave', 'Emergency Leave', 'Unpaid Leave',
  ];

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final now    = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart
          ? (_startDate ?? now)
          : (_endDate ?? _startDate ?? now),
      firstDate: DateTime(now.year - 1),
      lastDate:  DateTime(now.year + 2),
      builder:   (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate != null && _endDate!.isBefore(picked)) _endDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (_startDate == null || _endDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please select start and end dates'),
        backgroundColor: AppColors.warning,
      ));
      return;
    }
    if (_endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('End date cannot be before start date'),
        backgroundColor: AppColors.error,
      ));
      return;
    }
    final leave = LeaveModel(
      leaveType: _leaveType,
      startDate: _startDate!.toIso8601String(),
      endDate:   _endDate!.toIso8601String(),
      reason:    _reasonCtrl.text.trim().isEmpty ? null : _reasonCtrl.text.trim(),
      status:    'PENDING',
    );
    context.read<LeaveBloc>().add(CreateLeaveEvent(leave));
    Navigator.pop(context);
  }

  String _fmt(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final surface      = AppTheme.surface(context);
    final borderColor  = AppTheme.border(context);
    final textPrimary  = AppTheme.textPrimary(context);
    final bottomPad    = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 20),
              width: 40, height: 4,
              decoration: BoxDecoration(
                  color: borderColor, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Row(
            children: [
              const Icon(Icons.beach_access_rounded,
                  color: AppColors.primary, size: 22),
              const SizedBox(width: 10),
              Text('New Leave Request',
                  style: AppTextStyles.titleLarge.copyWith(color: textPrimary)),
            ],
          ),
          const SizedBox(height: 20),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _leaveType,
                  dropdownColor: surface,
                  style: TextStyle(color: textPrimary, fontSize: 14),
                  decoration: AppTheme.inputDecorationOf(context, 'Leave Type',
                      icon: Icons.category_outlined),
                  items: _leaveTypes
                      .map((t) =>
                          DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (v) => setState(() => _leaveType = v!),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _datePicker(context, isStart: true)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(Icons.arrow_forward_rounded,
                          size: 16, color: AppTheme.textSecondary(context)),
                    ),
                    Expanded(child: _datePicker(context, isStart: false)),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _reasonCtrl,
                  maxLines: 3,
                  style: TextStyle(color: textPrimary),
                  textInputAction: TextInputAction.done,
                  decoration: AppTheme.inputDecorationOf(context,
                      'Reason (optional)', icon: Icons.notes_rounded),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    style: AppTheme.primaryButtonStyle(),
                    onPressed: _submit,
                    icon: const Icon(Icons.send_rounded,
                        size: 18, color: Colors.white),
                    label: const Text('Submit Request'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _datePicker(BuildContext context, {required bool isStart}) {
    final date = isStart ? _startDate : _endDate;
    return GestureDetector(
      onTap: () => _pickDate(isStart: isStart),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        decoration: BoxDecoration(
          color: AppTheme.surface(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border(context)),
        ),
        child: Row(
          children: [
            Icon(
              isStart
                  ? Icons.calendar_today_outlined
                  : Icons.event_outlined,
              size: 16,
              color: AppTheme.textSecondary(context),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                date != null ? _fmt(date) : (isStart ? 'Start Date' : 'End Date'),
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: date != null
                      ? AppTheme.textPrimary(context)
                      : AppTheme.textSecondary(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
