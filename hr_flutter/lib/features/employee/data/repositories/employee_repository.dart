import 'package:dio/dio.dart';

import '../../../../core/errors/failures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/network/auth_dio.dart';
import '../models/employee_model.dart';

/// Employee + department API repository.
class EmployeeRepository {
  EmployeeRepository(this._dio);

  final Dio _dio;

  Future<Result<List<Employee>>> list({int skip = 0, int limit = 100}) =>
      guard(() async {
        final res = await _dio.get<List<dynamic>>(
          '${AppConstants.apiPrefix}/employees/',
          queryParameters: {'skip': skip, 'limit': limit},
        );
        _check(res);
        return (res.data as List)
            .map((e) => Employee.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      });

  Future<Result<Employee>> byId(String id) => guard(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          '${AppConstants.apiPrefix}/employees/$id',
        );
        _check(res);
        return Employee.fromJson(res.data!);
      });

  Future<Result<List<Employee>>> search(String q) => guard(() async {
        final res = await _dio.get<List<dynamic>>(
          '${AppConstants.apiPrefix}/employees/search',
          queryParameters: {'q': q},
        );
        _check(res);
        return (res.data as List)
            .map((e) => Employee.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      });

  Future<Result<EmployeeStats>> stats() => guard(() async {
        final res = await _dio.get<Map<String, dynamic>>(
          '${AppConstants.apiPrefix}/employees/stats',
        );
        _check(res);
        final d = res.data!;
        return EmployeeStats(
          total: (d['total'] as num?)?.toInt() ?? 0,
          active: ((d['admins'] as num?)?.toInt() ?? 0) +
              ((d['managers'] as num?)?.toInt() ?? 0) +
              ((d['staff'] as num?)?.toInt() ?? 0),
          inactive: 0,
          byRole: {
            'ADMIN': (d['admins'] as num?)?.toInt() ?? 0,
            'MANAGER': (d['managers'] as num?)?.toInt() ?? 0,
            'STAFF': (d['staff'] as num?)?.toInt() ?? 0,
          },
        );
      });

  Future<Result<Employee>> create({
    required Employee employee,
    required String password,
  }) =>
      guard(() async {
        final res = await _dio.post<Map<String, dynamic>>(
          '${AppConstants.apiPrefix}/employees/',
          data: employee.toCreateJson(password: password),
        );
        _check(res);
        return Employee.fromJson(res.data!);
      });

  Future<Result<Employee>> update(Employee employee) => guard(() async {
        final res = await _dio.patch<Map<String, dynamic>>(
          '${AppConstants.apiPrefix}/employees/${employee.id}',
          data: employee.toUpdateJson(),
        );
        _check(res);
        return Employee.fromJson(res.data!);
      });

  Future<Result<void>> delete(String id) => guard(() async {
        await _dio.delete('${AppConstants.apiPrefix}/employees/$id');
      });

  Future<Result<List<Department>>> departments() => guard(() async {
        final res = await _dio.get<List<dynamic>>(
          '${AppConstants.apiPrefix}/departments/',
        );
        _check(res);
        return (res.data as List)
            .map((e) => Department.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      });
}

void _check(Response res) {
  if (res.statusCode != 200 && res.statusCode != 201) {
    final data = res.data;
    var msg = 'Request failed';
    if (data is Map && data['detail'] is String) msg = data['detail'];
    throw ServerFailure(msg, code: res.statusCode);
  }
}

final employeeRepositoryProvider = Provider<EmployeeRepository>(
  (ref) => EmployeeRepository(ref.watch(authDioProvider)),
);
