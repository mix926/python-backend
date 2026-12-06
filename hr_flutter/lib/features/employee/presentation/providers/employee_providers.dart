import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_result.dart';
import '../../data/models/employee_model.dart';
import '../../data/repositories/employee_repository.dart';

/// Employee list with client-side search, auto-refreshable.
final employeeListProvider =
    StateNotifierProvider<EmployeeListController, AsyncValue<List<Employee>>>(
  (ref) => EmployeeListController(ref)..load(),
);

class EmployeeListController extends StateNotifier<AsyncValue<List<Employee>>> {
  EmployeeListController(this._ref) : super(const AsyncValue.loading());

  final Ref _ref;
  String _query = '';

  Future<void> load() async {
    state = const AsyncValue.loading();
    final repo = _ref.read(employeeRepositoryProvider);
    final result = _query.isEmpty
        ? await repo.list()
        : await repo.search(_query);
    result.when(
      success: (employees) {
        // De-dup by id — the /search endpoint matches multiple fields.
        final seen = <String>{};
        final unique =
            employees.where((e) => seen.add(e.id)).toList();
        state = AsyncValue.data(unique);
      },
      failure: (f) => state = AsyncValue.error(f, StackTrace.current),
    );
  }

  void setQuery(String q) {
    _query = q.trim();
    load();
  }

  Future<void> refresh() => load();
}

/// Single employee lookup.
final employeeDetailProvider =
    FutureProvider.family<Employee?, String?>((ref, id) async {
  if (id == null || id.isEmpty) return null;
  final repo = ref.watch(employeeRepositoryProvider);
  final result = await repo.byId(id);
  return result.valueOrNull;
});

/// Global employee stats (for admin dashboard).
final employeeStatsProvider = FutureProvider<EmployeeStats>((ref) async {
  final repo = ref.watch(employeeRepositoryProvider);
  final result = await repo.stats();
  return result.valueOrNull ?? const EmployeeStats(total: 0, active: 0, inactive: 0);
});

/// Departments for form dropdowns.
final departmentListProvider = FutureProvider<List<Department>>((ref) async {
  final repo = ref.watch(employeeRepositoryProvider);
  final result = await repo.departments();
  return result.valueOrNull ?? [];
});
