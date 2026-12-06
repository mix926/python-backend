import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';

/// App shell hosting the bottom navigation and the branch navigators.
class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    (icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard, label: 'Home'),
    (icon: Icons.schedule_outlined, activeIcon: Icons.schedule, label: 'Attendance'),
    (icon: Icons.event_note_outlined, activeIcon: Icons.event_note, label: 'Leave'),
    (icon: Icons.payments_outlined, activeIcon: Icons.payments, label: 'Payroll'),
    (icon: Icons.person_outline, activeIcon: Icons.person, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (i) =>
            navigationShell.goBranch(i, initialLocation: i == navigationShell.currentIndex),
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primaryLight,
        surfaceTintColor: Colors.white,
        destinations: [
          for (final tab in _tabs)
            NavigationDestination(
              icon: Icon(tab.icon),
              selectedIcon: Icon(tab.activeIcon, color: AppColors.primary),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}
