import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/feedback_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../providers/employee_providers.dart';

class EmployeeDetailScreen extends ConsumerWidget {
  const EmployeeDetailScreen({super.key, this.employeeId});

  final String? employeeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final employee = ref.watch(employeeDetailProvider(employeeId));
    final sessionRole = ref.watch(sessionControllerProvider.select(
      (s) => s.role,
    ));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Employee Profile'),
        actions: [
          employee.maybeWhen(
            data: (e) => e != null && sessionRole.isAdmin
                ? IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        context.go('/profile/employees/edit?id=${e.id}'),
                  )
                : null,
            orElse: () => null,
          ),
        ],
      ),
      body: employee.when(
        data: (e) {
          if (e == null) {
            return const EmptyState(
              icon: Icons.person_off_outlined,
              title: 'Employee not found',
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // ── Header ─────────────────────────────
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      InitialsAvatar(
                        firstName: e.firstName,
                        lastName: e.lastName,
                        photoUrl: e.photoPath,
                        size: 76,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        e.fullName,
                        style: AppTextStyles.headline,
                      ),
                      const SizedBox(height: 4),
                      Text(e.position ?? '—', style: AppTextStyles.body),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          RoleBadge(role: e.role),
                          const SizedBox(width: 8),
                          StatusBadge(
                            label: e.status ?? 'ACTIVE',
                            color: (e.status ?? 'ACTIVE').toUpperCase() ==
                                    'ACTIVE'
                                ? AppColors.success
                                : AppColors.danger,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Contact ─────────────────────────────
                SectionCard(
                  title: 'Contact',
                  leading: const Icon(Icons.contact_mail_outlined, size: 16),
                  children: [
                    InfoRow(icon: Icons.mail_outline, label: 'Email', value: e.email),
                    InfoRow(icon: Icons.phone_outlined, label: 'Phone', value: e.phone ?? '—'),
                    InfoRow(icon: Icons.home_outlined, label: 'Address', value: e.address ?? '—'),
                  ],
                ),
                const SizedBox(height: 16),

                // ── Employment ─────────────────────────
                SectionCard(
                  title: 'Employment',
                  leading: const Icon(Icons.work_outline, size: 16),
                  children: [
                    InfoRow(
                      icon: Icons.badge_outlined,
                      label: 'Employee ID',
                      value: e.id.substring(0, 8).toUpperCase(),
                    ),
                    InfoRow(
                      icon: Icons.cake_outlined,
                      label: 'Date of birth',
                      value: Fmt.date(e.dateOfBirth),
                    ),
                    InfoRow(
                      icon: Icons.event_available_outlined,
                      label: 'Hire date',
                      value: Fmt.date(e.hireDate),
                    ),
                    InfoRow(
                      icon: Icons.access_time_outlined,
                      label: 'Joined',
                      value: Fmt.date(e.createdAt),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
        loading: () => const ShimmerList(itemHeight: 90, itemCount: 3),
        error: (err, _) =>
            ErrorState(message: err.toString(), onRetry: () => ref.invalidate(employeeDetailProvider(employeeId))),
      ),
    );
  }
}
