import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_result.dart';
import '../../../../core/network/auth_dio.dart';
import '../models/payroll_model.dart';

/// Payroll API repository.
class PayrollRepository {
  PayrollRepository(this._dio);

  final Dio _dio;

  /// List payrolls (management sees all, staff sees own).
  Future<Result<List<Payroll>>> list() => guard(() async {
        final res = await _dio
            .get<List<dynamic>>('${AppConstants.apiPrefix}/payroll/');
        return (res.data as List)
            .map((e) => Payroll.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      });

  Future<Result<Payroll>> byId(int id) => guard(() async {
        final res = await _dio
            .get<Map<String, dynamic>>('${AppConstants.apiPrefix}/payroll/$id');
        return Payroll.fromJson(res.data!);
      });
}

final payrollRepositoryProvider = Provider<PayrollRepository>(
  (ref) => PayrollRepository(ref.watch(authDioProvider)),
);
