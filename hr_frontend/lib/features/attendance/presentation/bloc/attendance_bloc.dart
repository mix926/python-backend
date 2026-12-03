import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/attendance_api_service.dart';
import '../../data/models/attendance_model.dart';
import '../../data/models/attendance_user_info_model.dart';
import 'attendance_event.dart';
import 'attendance_state.dart';

class AttendanceBloc extends Bloc<AttendanceEvent, AttendanceState> {
  final AttendanceApiService _apiService;

  AttendanceBloc(this._apiService) : super(AttendanceInitialState()) {
    on<LoadAttendancesEvent>(_onLoadAttendances);
    on<LoadTeamAttendanceEvent>(_onLoadTeamAttendance);
    on<CheckInEvent>(_onCheckIn);
    on<CheckOutEvent>(_onCheckOut);
  }

  /// Management view: all staff attendance (ADMIN/MANAGER only)
  Future<void> _onLoadTeamAttendance(
    LoadTeamAttendanceEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(AttendanceLoadingState());
    final result = await _apiService.getAllAttendances(
      dateFrom: event.dateFrom,
      dateTo: event.dateTo,
    );

    result.fold(
      (failure) => emit(AttendanceErrorState(failure.message)),
      (records) => emit(TeamAttendanceLoadedState(
        records: records,
        dateFrom: event.dateFrom,
        dateTo: event.dateTo,
      )),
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
