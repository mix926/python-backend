import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/leave_model.dart';
import '../../data/repositories/leave_repository.dart';

/// Leave list (server decides scope: all for management, own for staff).
final leaveListProvider =
    FutureProvider.autoDispose<List<LeaveRequest>>((ref) async {
  final repo = ref.watch(leaveRepositoryProvider);
  final result = await repo.list();
  return result.when(
    success: (v) => v,
    failure: (f) => throw f,
  );
});

/// Leave stats.
final leaveStatsProvider =
    FutureProvider.autoDispose<LeaveStats>((ref) async {
  final repo = ref.watch(leaveRepositoryProvider);
  final result = await repo.stats();
  return result.when(
    success: (v) => v,
    failure: (f) => throw f,
  );
});

/// Pending-only list used by the approvals screen (management).
final pendingLeaveProvider =
    FutureProvider.autoDispose<List<LeaveRequest>>((ref) async {
  final all = await ref.watch(leaveListProvider.future);
  return all.where((l) => l.isPending).toList();
});

/// Submit a new request / decide on one; invalidates lists on success.
class LeaveActions {
  LeaveActions(this._repo, this._ref);

  final LeaveRepository _repo;
  final Ref _ref;

  void _refresh() {
    _ref.invalidate(leaveListProvider);
    _ref.invalidate(leaveStatsProvider);
  }

  /// Returns null on success, error message otherwise.
  Future<String?> submit({
    required String leaveType,
    required DateTime startDate,
    required DateTime endDate,
    String? reason,
  }) async {
    if (endDate.isBefore(startDate)) return 'End date must be after start date';
    final result = await _repo.create(
      leaveType: leaveType,
      startDate: startDate,
      endDate: endDate,
      reason: reason,
    );
    return result.when(
      success: (_) {
        _refresh();
        return null;
      },
      failure: (f) => f.message,
    );
  }

  Future<String?> decide({required String leaveId, required bool approve}) async {
    final result = await _repo.decide(leaveId: leaveId, approve: approve);
    return result.when(
      success: (_) {
        _refresh();
        return null;
      },
      failure: (f) => f.message,
    );
  }
}

final leaveActionsProvider = Provider<LeaveActions>(
  (ref) => LeaveActions(ref.watch(leaveRepositoryProvider), ref),
);
