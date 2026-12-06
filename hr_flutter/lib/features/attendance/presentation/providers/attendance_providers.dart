import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_result.dart';
import '../../data/models/attendance_model.dart';
import '../../data/repositories/attendance_repository.dart';

/// My attendance info (today + monthly stats).
final myAttendanceInfoProvider =
    FutureProvider.autoDispose<MyAttendanceInfo>((ref) async {
  final repo = ref.watch(attendanceRepositoryProvider);
  final result = await repo.myInfo();
  return result.when(
    success: (v) => v,
    failure: (f) => throw f,
  );
});

/// My attendance history.
final myAttendanceHistoryProvider =
    FutureProvider.autoDispose<List<AttendanceRecord>>((ref) async {
  final repo = ref.watch(attendanceRepositoryProvider);
  final result = await repo.myHistory();
  return result.when(
    success: (v) => v,
    failure: (f) => throw f,
  );
});

/// Today's live overview (management).
final todayOverviewProvider =
    FutureProvider.autoDispose<TodayOverview>((ref) async {
  final repo = ref.watch(attendanceRepositoryProvider);
  final result = await repo.todayOverview();
  return result.when(
    success: (v) => v,
    failure: (f) => throw f,
  );
});

// ── Team (management) attendance list with filters ──────────────

class TeamAttendanceFilter {
  const TeamAttendanceFilter({this.dateFrom, this.dateTo});

  final DateTime? dateFrom;
  final DateTime? dateTo;

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String? get dateFromStr => dateFrom == null ? null : _ymd(dateFrom!);
  String? get dateToStr => dateTo == null ? null : _ymd(dateTo!);

  TeamAttendanceFilter copyWith({DateTime? dateFrom, DateTime? dateTo}) =>
      TeamAttendanceFilter(
        dateFrom: dateFrom ?? this.dateFrom,
        dateTo: dateTo ?? this.dateTo,
      );
}

class TeamAttendanceController
    extends StateNotifier<AsyncValue<List<TeamAttendanceRecord>>> {
  TeamAttendanceController(this._repo) : super(const AsyncValue.loading()) {
    load();
  }

  final AttendanceRepository _repo;
  var _filter = const TeamAttendanceFilter();
  List<TeamAttendanceRecord> _raw = [];
  String _search = '';

  TeamAttendanceFilter get filter => _filter;
  String get search => _search;

  Future<void> load() async {
    state = const AsyncValue.loading();
    final result = await _repo.all(
      dateFrom: _filter.dateFromStr,
      dateTo: _filter.dateToStr,
    );
    result.when(
      success: (records) {
        _raw = records;
        _applySearch();
      },
      failure: (f) => state = AsyncValue.error(f, StackTrace.current),
    );
  }

  Future<void> setFilter(TeamAttendanceFilter f) async {
    _filter = f;
    await load();
  }

  void setSearch(String q) {
    _search = q.trim();
    _applySearch();
  }

  void _applySearch() {
    if (_search.isEmpty) {
      state = AsyncValue.data(_raw);
      return;
    }
    final lower = _search.toLowerCase();
    state = AsyncValue.data(_raw
        .where((r) =>
            (r.employeeName ?? '').toLowerCase().contains(lower) ||
            (r.employeeEmail ?? '').toLowerCase().contains(lower) ||
            r.employeeId.toLowerCase().contains(lower) ||
            (r.department ?? '').toLowerCase().contains(lower))
        .toList());
  }
}

final teamAttendanceProvider = StateNotifierProvider<
    TeamAttendanceController, AsyncValue<List<TeamAttendanceRecord>>>(
  (ref) => TeamAttendanceController(ref.watch(attendanceRepositoryProvider)),
);

// ── Check-in / check-out actions ────────────────────────────────

class CheckInOutController extends StateNotifier<bool> {
  CheckInOutController(this._repo, this._ref) : super(false);

  final AttendanceRepository _repo;
  final Ref _ref;

  /// Returns the error message on failure, null on success.
  Future<String?> checkIn() => _action(repoCall: _repo.checkIn);

  Future<String?> checkOut() => _action(repoCall: _repo.checkOut);

  Future<String?> _action(
      {required Future<Result<AttendanceRecord>> Function() repoCall}) async {
    state = true;
    try {
      final result = await repoCall();
      if (result is Success<AttendanceRecord>) {
        _ref.invalidate(myAttendanceInfoProvider);
        _ref.invalidate(myAttendanceHistoryProvider);
        _ref.invalidate(todayOverviewProvider);
        return null;
      }
      return (result as Err<AttendanceRecord>).failure.message;
    } finally {
      state = false;
    }
  }
}

final checkInOutProvider = StateNotifierProvider<CheckInOutController, bool>(
  (ref) => CheckInOutController(
    ref.watch(attendanceRepositoryProvider),
    ref,
  ),
);
