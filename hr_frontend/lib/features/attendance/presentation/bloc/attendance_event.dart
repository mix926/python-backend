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

/// Filter team attendance by date range, status, and search query
class FilterTeamAttendanceEvent extends AttendanceEvent {
  final String? dateFrom;        // YYYY-MM-DD
  final String? dateTo;          // YYYY-MM-DD
  final Set<String>? statusFilter; // Set of: PRESENT, LATE, ABSENT, NOT_CHECKED_IN
  final String? searchQuery;     // Employee name or ID

  FilterTeamAttendanceEvent({
    this.dateFrom,
    this.dateTo,
    this.statusFilter,
    this.searchQuery,
  });
}

/// Periodic refresh of the real-time overview only (no loading state —
/// keeps the manager view usable while it updates every ~30s).
class RefreshTodayOverviewEvent extends AttendanceEvent {}

/// Check in for today
class CheckInEvent extends AttendanceEvent {}

/// Check out for today
class CheckOutEvent extends AttendanceEvent {}
