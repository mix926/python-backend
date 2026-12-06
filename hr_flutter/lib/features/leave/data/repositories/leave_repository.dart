import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/network/auth_dio.dart';
import '../models/leave_model.dart';

/// Leave API repository.
class LeaveRepository {
  LeaveRepository(this._dio);

  final Dio _dio;

  Future<Result<List<LeaveRequest>>> list() => guard(() async {
        final res = await _dio
            .get<List<dynamic>>('${AppConstants.apiPrefix}/leaves');
        return (res.data as List)
            .map((e) => LeaveRequest.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      });

  Future<Result<LeaveStats>> stats() => guard(() async {
        final res = await _dio
            .get<Map<String, dynamic>>('${AppConstants.apiPrefix}/leaves/stats');
        return LeaveStats.fromJson(res.data!);
      });

  Future<Result<LeaveRequest>> create({
    required String leaveType,
    required DateTime startDate,
    required DateTime endDate,
    String? reason,
  }) =>
      guard(() async {
        final res = await _dio.post<Map<String, dynamic>>(
          '${AppConstants.apiPrefix}/leaves',
          data: {
            'leave_type': leaveType,
            'start_date':
                startDate.toIso8601String().substring(0, 10),
            'end_date': endDate.toIso8601String().substring(0, 10),
            'reason': reason,
          },
        );
        return LeaveRequest.fromJson(res.data!);
      });

  /// Approve or reject (ADMIN/MANAGER only).
  Future<Result<LeaveRequest>> decide({
    required String leaveId,
    required bool approve,
  }) =>
      guard(() async {
        final res = await _dio.patch<Map<String, dynamic>>(
          '${AppConstants.apiPrefix}/leaves/$leaveId/status',
          data: {'status': approve ? 'APPROVED' : 'REJECTED'},
        );
        return LeaveRequest.fromJson(res.data!);
      });
}

final leaveRepositoryProvider = Provider<LeaveRepository>(
  (ref) => LeaveRepository(ref.watch(authDioProvider)),
);
