import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/auth_dio.dart';
import '../../../../core/services/auth_session.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../data/models/employee_model.dart';
import '../providers/employee_providers.dart';

class EmployeeListScreen extends ConsumerStatefulWidget {
  const EmployeeListScreen({super.key});

  @override
  ConsumerState<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends ConsumerState<EmployeeListScreen> {
  @override
  Widget build(BuildContext context) {
    final employees = ref.watch(employeeListProvider);
    final role = ref.watch(sessionControllerProvider).role;
    final canCreate = role.isAdmin;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Employees'),
        actions: [
          IconButton(
            onPressed: () => ref.read(employeeListProvider.notifier).load(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () => context.go('/profile/employees/new'),
              icon: const Icon(Icons.person_add_alt),
              label: const Text('Add'),
            )
          : null,
      body: Column(
        children: [
          // ── Search ────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) =>
                  ref.read(employeeListProvider.notifier).setQuery(v),
              decoration: const InputDecoration(
                hintText: 'Search by name, email or position...',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),
          // ── List ──────────────────────────────────────
          Expanded(
            child: employees.when(
              data: (list) => RefreshIndicator(
                onRefresh: () =>
                    ref.read(employeeListProvider.notifier).refresh(),
                child: list.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 120),
                          EmptyState(
                            icon: Icons.people_outline,
                            title: 'No employees found',
                            message: 'Try a different search term.',
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, i) =>
                            _EmployeeCard(employee: list[i]),
                      ),
              ),
              loading: () => const ShimmerList(itemHeight: 78),
              error: (e, _) => ErrorState(
                message: e.toString(),
                onRetry: () => ref.read(employeeListProvider.notifier).load(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmployeeCard extends StatelessWidget {
  const _EmployeeCard({required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () =>
          context.go('/profile/employees/detail?id=${employee.id}'),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            InitialsAvatar(
              firstName: employee.firstName,
              lastName: employee.lastName,
              photoUrl: employee.photoPath,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          employee.fullName,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      RoleBadge(role: employee.role),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    employee.position ?? 'No position',
                    style: AppTextStyles.caption,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    employee.email,
                    style: AppTextStyles.caption
                        .copyWith(color: AppColors.textHint),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }
}
