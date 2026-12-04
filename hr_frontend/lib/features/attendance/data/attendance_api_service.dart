import 'package:dio/dio.dart';
import '../../../../core/utils/constants.dart';
import '../../../../core/errors/result.dart';
import 'models/attendance_model.dart';
import 'models/attendance_user_info_model.dart';
import 'models/team_attendance_model.dart';
import 'models/today_overview_model.dart';

class AttendanceApiService {
  final Dio _dio;

  AttendanceApiService(this._dio);

  /// Safely extract the error detail from a DioException response.
  /// The server may return a Map (e.g. {"detail": "..."}) or a plain String.
  String _extractDetail(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map<String, dynamic>) {
      return data['detail']?.toString() ?? fallback;
    }
    if (data is String && data.isNotEmpty) {
      return data;
    }
    return fallback;
  }

  Future<Result<AttendanceModel>> checkIn() async {
    try {
      final response = await _dio.post('/api/v1/attendance/check-in');
      return Result.success(AttendanceModel.fromJson(response.data));
    } on DioException catch (e) {
      return Result.failure(ServerFailure(
        message: _extractDetail(e, 'Failed to check-in'),
      ));
    } catch (e) {
      return Result.failure(ServerFailure(message: e.toString()));
    }
  }

  Future<Result<AttendanceModel>> checkOut() async {
    try {
      final response = await _dio.post('/api/v1/attendance/check-out');
      return Result.success(AttendanceModel.fromJson(response.data));
    } on DioException catch (e) {
      return Result.failure(ServerFailure(
        message: _extractDetail(e, 'Failed to check-out'),
      ));
    } catch (e) {
      return Result.failure(ServerFailure(message: e.toString()));
    }
  }

  Future<Result<AttendanceUserInfo>> getMyInfo() async {
    try {
      final response = await _dio.get(AppConstants.attendanceMeEndpoint);
      return Result.success(AttendanceUserInfo.fromJson(response.data));
    } on DioException catch (e) {
      return Result.failure(ServerFailure(
        message: _extractDetail(e, 'Failed to load user info'),
      ));
    } catch (e) {
      return Result.failure(ServerFailure(message: e.toString()));
    }
  }

  /// The current user's OWN records (correct for ADMIN/MANAGER too).
  /// Admin/Manager manually add (or update) an attendance record for any employee.
  Future<Result<TeamAttendanceRecord>> adminAddAttendance({
    required String employeeId,
    required String date,
    String? checkInTime,
    String? checkOutTime,
    String status = 'PRESENT',
  }) async {
    try {
      final response = await _dio.post(
        AppConstants.attendanceAdminAddEndpoint,
        data: {
          'employee_id':     employeeId,
          'date':            date,
          'check_in_time':   checkInTime,
          'check_out_time':  checkOutTime,
          'status':          status,
        },
      );
      return Result.success(TeamAttendanceRecord.fromJson(response.data));
    } on DioException catch (e) {
      return Result.failure(ServerFailure(
        message: _extractDetail(e, 'Failed to add attendance record'),
      ));
    } catch (e) {
      return Result.failure(ServerFailure(message: e.toString()));
    }
  }

  /// Management view: all staff attendance with employee info.
  /// Only ADMIN/MANAGER tokens succeed (backend returns 403 otherwise).
  Future<Result<List<TeamAttendanceRecord>>> getAllAttendances({
    String? dateFrom,
    String? dateTo,
    String? employeeId,
  }) async {
    try {
      final query = <String, dynamic>{};
      if (dateFrom != null) query['date_from'] = dateFrom;
      if (dateTo != null) query['date_to'] = dateTo;
      if (employeeId != null) query['employee_id'] = employeeId;

      final response = await _dio.get(
        AppConstants.attendanceAllEndpoint,
        queryParameters: query,
      );
      final List<dynamic> data = response.data;
      return Result.success(
        data.map((json) => TeamAttendanceRecord.fromJson(json)).toList(),
      );
    } on DioException catch (e) {
      return Result.failure(ServerFailure(
        message: _extractDetail(e, 'Failed to load team attendance'),
      ));
    } catch (e) {
      return Result.failure(ServerFailure(message: e.toString()));
    }
  }

  /// Real-time staff roster for today (ADMIN/MANAGER only).
  /// Includes every active employee, even those who have not checked in.
  Future<Result<TodayOverview>> getTodayOverview() async {
    try {
      final response =
          await _dio.get(AppConstants.attendanceTodayOverviewEndpoint);
      return Result.success(
          TodayOverview.fromJson(response.data as Map<String, dynamic>));
    } on DioException catch (e) {
      return Result.failure(ServerFailure(
        message: _extractDetail(e, 'Failed to load today overview'),
      ));
    } catch (e) {
      return Result.failure(ServerFailure(message: e.toString()));
    }
  }

  Future<Result<List<AttendanceModel>>> getAttendances() async {
    try {
      final response = await _dio.get(AppConstants.attendanceMyEndpoint);
      final List<dynamic> data = response.data;
      return Result.success(data.map((json) => AttendanceModel.fromJson(json)).toList());
    } on DioException catch (e) {
      return Result.failure(ServerFailure(
        message: _extractDetail(e, 'Failed to load attendances'),
      ));
    } catch (e) {
      return Result.failure(ServerFailure(message: e.toString()));
    }
  }
}
