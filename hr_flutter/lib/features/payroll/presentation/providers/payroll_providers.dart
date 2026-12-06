import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/payroll_model.dart';
import '../../data/repositories/payroll_repository.dart';

final payrollListProvider =
    FutureProvider.autoDispose<List<Payroll>>((ref) async {
  final repo = ref.watch(payrollRepositoryProvider);
  final result = await repo.list();
  return result.when(
    success: (v) => v,
    failure: (f) => throw f,
  );
});

final payrollDetailProvider =
    FutureProvider.autoDispose.family<Payroll?, int>((ref, id) async {
  final repo = ref.watch(payrollRepositoryProvider);
  final result = await repo.byId(id);
  return result.valueOrNull;
});
