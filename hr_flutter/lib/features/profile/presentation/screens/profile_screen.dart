import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/auth_dio.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/common_widgets.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../auth/presentation/providers/auth_controller.dart';
import '../../../attendance/presentation/providers/attendance_providers.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider).session;
    final info = ref.watch(myAttendanceInfoProvider).valueOrNull;

    if (session == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Header ───────────────────────────────────
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                InitialsAvatar(
                  firstName: session.firstName,
                  lastName: session.lastName,
                  photoUrl: info?.photoPath,
                  size: 80,
                ),
                const SizedBox(height: 14),
                Text(
                  session.fullName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  info?.position ?? session.email,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 10),
                RoleBadge(role: session.role),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── Contact ─────────────────────────────────
          SectionCard(
            title: 'Contact',
            leading: const Icon(Icons.contact_page_outlined, size: 16),
            children: [
              InfoRow(icon: Icons.mail_outline, label: 'Email', value: session.email),
              InfoRow(icon: Icons.phone_outlined, label: 'Phone', value: info?.phone ?? '—'),
              InfoRow(
                  icon: Icons.apartment_outlined,
                  label: 'Department',
                  value: info?.department ?? '—'),
            ],
          ),
          const SizedBox(height: 16),

          // ── Quick links ─────────────────────────────
          SectionCard(
            title: 'Quick links',
            leading: const Icon(Icons.link_outlined, size: 16),
            children: [
              _linkTile(
                context,
                icon: Icons.people_outline,
                title: 'Employee directory',
                onTap: () => context.go('/profile/employees'),
              ),
              _linkTile(
                context,
                icon: Icons.notifications_outlined,
                title: 'Notifications',
                onTap: () => context.go('/profile/notifications'),
              ),
              _linkTile(
                context,
                icon: Icons.payments_outlined,
                title: 'My payslips',
                onTap: () => context.go('/payroll'),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Logout ──────────────────────────────────
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.dangerLight,
              foregroundColor: AppColors.danger,
              elevation: 0,
            ),
            onPressed: () => _confirmLogout(context, ref),
            icon: const Icon(Icons.logout),
            label: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  Widget _linkTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon, color: AppColors.primary, size: 22),
        title: Text(title, style: AppTextStyles.body),
        trailing:
            const Icon(Icons.chevron_right, color: AppColors.textHint),
        onTap: onTap,
      );

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Sign out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              ref.read(authControllerProvider.notifier).logout();
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}
