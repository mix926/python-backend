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
import '../../data/models/leave_model.dart';
import '../providers/leave_providers.dart';

class LeaveListScreen extends ConsumerWidget {
  const LeaveListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaves = ref.watch(leaveListProvider);
    final stats = ref.watch(leaveStatsProvider);
    final isManagement = ref.watch(
      sessionControllerProvider.select((s) => s.role.isManagement),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Leave'),
        actions: [
          if (isManagement)
            TextButton(
              onPressed: () => context.go('/leave/approvals'),
              child: const Text('Approvals'),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showRequestSheet(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Request'),
      ),
      body: Column(
        children: [
          // ── Stats ─────────────────────────────────────
          SizedBox(
            height: 88,
            child: stats.when(
              data: (s) => ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                children: [
                  _statChip('Pending', s.pending, AppColors.warning),
                  const SizedBox(width: 8),
                  _statChip('Approved', s.approved, AppColors.success),
                  const SizedBox(width: 8),
                  _statChip('Rejected', s.rejected, AppColors.danger),
                  const SizedBox(width: 8),
                  _statChip('Total', s.total, AppColors.primary),
                ],
              ),
              loading: () => const Center(
                child: SizedBox(
                  height: 24,
                  width: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ),
          // ── List ───────────────────────────────────────
          Expanded(
            child: leaves.when(
              loading: () => const ShimmerList(itemHeight: 96),
              error: (e, _) => ErrorState(
                message: e.toString(),
                onRetry: () => ref.invalidate(leaveListProvider),
              ),
              data: (list) => list.isEmpty
                  ? const EmptyState(
                      icon: Icons.beach_access_outlined,
                      title: 'No leave requests',
                      message: 'Tap "Request" to submit your first one.',
                    )
                  : RefreshIndicator(
                      onRefresh: () async => ref.invalidate(leaveListProvider),
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _LeaveCard(leave: list[i]),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statChip(String label, int value, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(Icons.circle, size: 10, color: color),
            const SizedBox(width: 8),
            Text('$value',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(width: 6),
            Text(label, style: AppTextStyles.caption),
          ],
        ),
      );

  void _showRequestSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _RequestSheet(),
    );
  }
}

// ── Leave card ────────────────────────────────────────────────────

class _LeaveCard extends ConsumerWidget {
  const _LeaveCard({required this.leave});

  final LeaveRequest leave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = AppColors.attendanceStatus(leave.status);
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
              Expanded(
                child: Text(
                  leave.employeeFullName ?? 'My request',
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              StatusBadge(label: leave.status, color: color),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.event, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${Fmt.date(leave.startDate)} → ${Fmt.date(leave.endDate)} '
                  '(${leave.daysRequested} ${leave.daysRequested == 1 ? 'day' : 'days'})',
                  style: AppTextStyles.body,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.category_outlined,
                  size: 15, color: AppColors.textHint),
              const SizedBox(width: 6),
              Text(leave.leaveType, style: AppTextStyles.caption),
              const Spacer(),
              Text(
                'Submitted ${Fmt.dateShort(leave.createdAt)}',
                style: AppTextStyles.caption,
              ),
            ],
          ),
          if (leave.reason != null && leave.reason!.isNotEmpty) ...[
            const Divider(height: 14),
            Text(leave.reason!, style: AppTextStyles.caption),
          ],
          // Inline decision for managers viewing pending requests
          if (leave.isPending && _isManager(ref))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ApprovalActions(
                onApprove: () async {
                  final err = await ref.read(leaveActionsProvider).decide(
                      leaveId: leave.id, approve: true);
                  _snack(context, err, ok: err == null);
                },
                onReject: () async {
                  final err = await ref.read(leaveActionsProvider).decide(
                      leaveId: leave.id, approve: false);
                  _snack(context, err, ok: err == null);
                },
              ),
            ),
        ],
      ),
    );
  }

  bool _isManager(WidgetRef ref) => ref.watch(
        sessionControllerProvider.select((s) => s.role.isManagement),
      );

  void _snack(BuildContext context, String? err, {required bool ok}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? 'Decision saved'),
        backgroundColor: ok ? AppColors.success : AppColors.danger,
      ),
    );
  }
}

// ── Request bottom sheet ──────────────────────────────────────────

class _RequestSheet extends ConsumerStatefulWidget {
  const _RequestSheet();

  @override
  ConsumerState<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends ConsumerState<_RequestSheet> {
  static const _types = [
    'Annual Leave',
    'Sick Leave',
    'Personal Leave',
    'Unpaid Leave',
  ];

  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  String _type = _types.first;
  DateTime _start = DateTime.now();
  DateTime _end = DateTime.now().add(const Duration(days: 1));
  bool _busy = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart
          ? _start
          : (_end.isAfter(_start) ? _end : _start.add(const Duration(days: 1))),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
        if (_end.isBefore(_start)) {
          _end = _start.add(const Duration(days: 1));
        }
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final err = await ref.read(leaveActionsProvider).submit(
          leaveType: _type,
          startDate: _start,
          endDate: _end,
          reason: _reason.text.trim().isEmpty ? null : _reason.text.trim(),
        );
    if (!mounted) return;
    setState(() => _busy = false);
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.danger),
      );
      return;
    }
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Leave request submitted'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('New Leave Request', style: AppTextStyles.title),
            const SizedBox(height: 18),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Leave type'),
              items: _types
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _type = v ?? _types.first),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(true),
                    icon: const Icon(Icons.calendar_today, size: 17),
                    label: Text(DateFormat('dd MMM').format(_start)),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.arrow_forward, size: 16),
                ),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(false),
                    icon: const Icon(Icons.calendar_month, size: 17),
                    label: Text(DateFormat('dd MMM yyyy').format(_end)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _reason,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Reason (optional)',
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Text('Submit Request'),
            ),
          ],
        ),
      ),
    );
  }
}
