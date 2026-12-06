import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/network/auth_dio.dart';
import '../models/attendance_model.dart';

/// Attendance API repository.
class AttendanceRepository {
  AttendanceRepository(this._dio);

  final Dio _dio;

  /// Current user's profile + today's attendance + monthly stats.
  Future<Result<MyAttendanceInfo>> myInfo() => guard(() async {
        final res = await _dio
            .get<Map<String, dynamic>>('${AppConstants.apiPrefix}/attendance/me');
        return MyAttendanceInfo.fromJson(res.data!);
      });

  /// Check in for today.
  Future<Result<AttendanceRecord>> checkIn() => guard(() async {
        final res = await _dio
            .post<Map<String, dynamic>>('${AppConstants.apiPrefix}/attendance/check-in');
        return AttendanceRecord.fromJson(res.data!);
      });

  /// Check out for today.
  Future<Result<AttendanceRecord>> checkOut() => guard(() async {
        final res = await _dio
            .post<Map<String, dynamic>>('${AppConstants.apiPrefix}/attendance/check-out');
        return AttendanceRecord.fromJson(res.data!);
      });

  /// My attendance history.
  Future<Result<List<AttendanceRecord>>> myHistory() => guard(() async {
        final res = await _dio
            .get<List<dynamic>>('${AppConstants.apiPrefix}/attendance/my');
        return (res.data as List)
            .map((e) => AttendanceRecord.fromJson(
                Map<String, dynamic>.from(e as Map)))
            .toList();
      });

  /// Today's live roster (ADMIN/MANAGER only).
  Future<Result<TodayOverview>> todayOverview() => guard(() async {
        final res = await _dio.get<Map<String, dynamic>>(
            '${AppConstants.apiPrefix}/attendance/today-overview');
        return TodayOverview.fromJson(res.data!);
      });

  /// Full management attendance list with filters.
  Future<Result<List<TeamAttendanceRecord>>> all({
    String? dateFrom,
    String? dateTo,
    String? employeeId,
    int limit = 500,
  }) =>
      guard(() async {
        final res = await _dio.get<List<dynamic>>(
          '${AppConstants.apiPrefix}/attendance/all',
          queryParameters: {
            if (dateFrom != null) 'date_from': dateFrom,
            if (dateTo != null) 'date_to': dateTo,
            if (employeeId != null) 'employee_id': employeeId,
            'limit': limit,
          },
        );
        return (res.data as List)
            .map((e) => TeamAttendanceRecord.fromJson(
                Map<String, dynamic>.from(e as Map)))
            .toList();
      });
}

final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => AttendanceRepository(ref.watch(authDioProvider)),
);
