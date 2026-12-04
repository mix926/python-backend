import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/result.dart';
import '../../data/attendance_api_service.dart';
import '../../data/models/attendance_model.dart';
import '../../data/models/attendance_user_info_model.dart';
import '../../data/models/team_attendance_model.dart';
import '../../data/models/today_overview_model.dart';
import 'attendance_event.dart';
import 'attendance_state.dart';

class AttendanceBloc extends Bloc<AttendanceEvent, AttendanceState> {
  final AttendanceApiService _apiService;

  AttendanceBloc(this._apiService) : super(AttendanceInitialState()) {
    on<LoadAttendancesEvent>(_onLoadAttendances);
    on<LoadTeamAttendanceEvent>(_onLoadTeamAttendance);
    on<FilterTeamAttendanceEvent>(_onFilterTeamAttendance);
    on<RefreshTodayOverviewEvent>(_onRefreshTodayOverview);
    on<CheckInEvent>(_onCheckIn);
    on<CheckOutEvent>(_onCheckOut);
  }

  /// Management view: all staff attendance (ADMIN/MANAGER only),
  /// loaded together with the real-time today-overview roster.
  Future<void> _onLoadTeamAttendance(
    LoadTeamAttendanceEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(AttendanceLoadingState());

    // Fire both requests concurrently — the history list and the
    // live roster are independent.
    final results = await Future.wait<dynamic>([
      _apiService.getAllAttendances(
        dateFrom: event.dateFrom,
        dateTo: event.dateTo,
      ),
      _apiService.getTodayOverview(),
    ]);
    final recordResult = results[0] as Result<List<TeamAttendanceRecord>>;
    final overviewResult = results[1] as Result<TodayOverview>;

    List<TeamAttendanceRecord> records = [];
    String? failureMessage;

    recordResult.fold(
      (failure) => failureMessage = failure.message,
      (list) => records = list,
    );
    if (failureMessage != null) {
      emit(AttendanceErrorState(failureMessage!));
      return;
    }

    // The overview is nice-to-have: if it fails we still show history.
    TodayOverview? overview;
    overviewResult.fold(
      (failure) => overview = null,
      (data) => overview = data,
    );

    emit(TeamAttendanceLoadedState(
      records: records,
      overview: overview,
      dateFrom: event.dateFrom,
      dateTo: event.dateTo,
    ));
  }

  /// Filter the team attendance records by date range, status, and search query.
  /// This applies client-side filtering on the existing loaded data.
  Future<void> _onFilterTeamAttendance(
    FilterTeamAttendanceEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(AttendanceLoadingState());

    // Fetch fresh data with the new date range
    final results = await Future.wait<dynamic>([
      _apiService.getAllAttendances(
        dateFrom: event.dateFrom,
        dateTo: event.dateTo,
      ),
      _apiService.getTodayOverview(),
    ]);
    final recordResult = results[0] as Result<List<TeamAttendanceRecord>>;
    final overviewResult = results[1] as Result<TodayOverview>;

    List<TeamAttendanceRecord> records = [];
    String? failureMessage;

    recordResult.fold(
      (failure) => failureMessage = failure.message,
      (list) => records = list,
    );
    if (failureMessage != null) {
      emit(AttendanceErrorState(failureMessage!));
      return;
    }

    // Apply client-side filtering: status and search
    if (event.statusFilter != null && event.statusFilter!.isNotEmpty) {
      records = records.where((r) {
        final status = r.status.toUpperCase();
        return event.statusFilter!.contains(status);
      }).toList();
    }

    if (event.searchQuery != null && event.searchQuery!.isNotEmpty) {
      records = records.where((r) => r.matchesQuery(event.searchQuery!)).toList();
    }

    // The overview is nice-to-have: if it fails we still show history.
    TodayOverview? overview;
    overviewResult.fold(
      (failure) => overview = null,
      (data) => overview = data,
    );

    emit(TeamAttendanceLoadedState(
      records: records,
      overview: overview,
      dateFrom: event.dateFrom,
      dateTo: event.dateTo,
      statusFilter: event.statusFilter,
      searchQuery: event.searchQuery,
    ));
  }

  /// Refresh only the live roster, preserving the current records in place.
  Future<void> _onRefreshTodayOverview(
    RefreshTodayOverviewEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    final current = state;
    if (current is! TeamAttendanceLoadedState) return;

    final result = await _apiService.getTodayOverview();
    result.fold(
      (failure) {
        // Keep the previous state on a transient failure — do not flash
        // an error for every 30s poll that hiccups.
      },
      (overview) {
        emit(TeamAttendanceLoadedState(
          records: current.records,
          overview: overview,
          dateFrom: current.dateFrom,
          dateTo: current.dateTo,
          statusFilter: current.statusFilter,
          searchQuery: current.searchQuery,
        ));
      },
    );
  }

  /// Load all attendance data, the current user's info, and find today's record
  Future<void> _onLoadAttendances(
    LoadAttendancesEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(AttendanceLoadingState());

    final attendanceResult = await _apiService.getAttendances();
    final userInfoResult = await _apiService.getMyInfo();

    List<AttendanceModel> attendances = [];
    bool loadFailed = false;
    String failureMessage = '';
    attendanceResult.fold(
      (failure) {
        loadFailed = true;
        failureMessage = failure.message;
      },
      (list) => attendances = list,
    );
    if (loadFailed) {
      emit(AttendanceErrorState(failureMessage));
      return;
    }

    AttendanceUserInfo? userInfo;
    userInfoResult.fold(
      (failure) => userInfo = null, // user info is non-critical — keep going
      (info) => userInfo = info,
    );

    final todayStr = _todayString();
    AttendanceModel? today;
    try {
      today = attendances.firstWhere((a) => a.date == todayStr);
    } catch (_) {
      today = null;
    }
    emit(AttendanceLoadedState(
      attendances: attendances,
      todayAttendance: today,
      userInfo: userInfo,
    ));
  }

  /// Check in and reload the list
  Future<void> _onCheckIn(
    CheckInEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(AttendanceLoadingState());
    final result = await _apiService.checkIn();

    result.fold(
      (failure) => emit(AttendanceErrorState(failure.message)),
      (attendance) {
        emit(AttendanceOperationSuccessState(
          message: 'Check-in successful! 🟢',
          attendance: attendance,
        ));
        add(LoadAttendancesEvent());
      },
    );
  }

  /// Check out and reload the list
  Future<void> _onCheckOut(
    CheckOutEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(AttendanceLoadingState());
    final result = await _apiService.checkOut();

    result.fold(
      (failure) => emit(AttendanceErrorState(failure.message)),
      (attendance) {
        emit(AttendanceOperationSuccessState(
          message: 'Check-out successful! 🔴',
          attendance: attendance,
        ));
        add(LoadAttendancesEvent());
      },
    );
  }

  String _todayString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }
}
