import 'package:flutter/foundation.dart';

@immutable
abstract class AttendanceEvent {}

/// Load all attendance records (or the current employee's own)
class LoadAttendancesEvent extends AttendanceEvent {}

/// Load the management view: all staff attendance (ADMIN/MANAGER only)
class LoadTeamAttendanceEvent extends AttendanceEvent {
  final String? dateFrom; // YYYY-MM-DD
  final String? dateTo;   // YYYY-MM-DD

  LoadTeamAttendanceEvent({this.dateFrom, this.dateTo});
}

/// Periodic refresh of the real-time overview only (no loading state —
/// keeps the manager view usable while it updates every ~30s).
class RefreshTodayOverviewEvent extends AttendanceEvent {}

/// Check in for today
class CheckInEvent extends AttendanceEvent {}

/// Check out for today
class CheckOutEvent extends AttendanceEvent {}
