import 'package:flutter/foundation.dart';
import '../../data/models/attendance_model.dart';
import '../../data/models/attendance_user_info_model.dart';
import '../../data/models/team_attendance_model.dart';

@immutable
abstract class AttendanceState {}

class AttendanceInitialState extends AttendanceState {}

class AttendanceLoadingState extends AttendanceState {}

/// Attendance data loaded successfully
class AttendanceLoadedState extends AttendanceState {
  final List<AttendanceModel> attendances;

  /// Today's attendance (null = not checked in yet)
  final AttendanceModel? todayAttendance;

  /// Current user's info + stats (for the user info card)
  final AttendanceUserInfo? userInfo;

  AttendanceLoadedState({
    required this.attendances,
    this.todayAttendance,
    this.userInfo,
  });
}

/// Check-in / Check-out / Operation success
class AttendanceOperationSuccessState extends AttendanceState {
  final String message;
  final AttendanceModel attendance;

  AttendanceOperationSuccessState({
    required this.message,
    required this.attendance,
  });
}

class AttendanceErrorState extends AttendanceState {
  final String message;
  AttendanceErrorState(this.message);
}

/// Management view loaded: all staff attendance records (ADMIN/MANAGER)
class TeamAttendanceLoadedState extends AttendanceState {
  final List<TeamAttendanceRecord> records;

  /// Active filters (for reloading / showing chips)
  final String? dateFrom;
  final String? dateTo;

  TeamAttendanceLoadedState({
    required this.records,
    this.dateFrom,
    this.dateTo,
  });
}
