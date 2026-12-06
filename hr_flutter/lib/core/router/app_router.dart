import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_controller.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/attendance/presentation/screens/attendance_screen.dart';
import '../../features/attendance/presentation/screens/team_attendance_screen.dart';
import '../../features/dashboard/presentation/screens/dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/home_shell.dart';
import '../../features/employee/presentation/screens/employee_detail_screen.dart';
import '../../features/employee/presentation/screens/employee_form_screen.dart';
import '../../features/employee/presentation/screens/employee_list_screen.dart';
import '../../features/leave/presentation/screens/leave_approval_screen.dart';
import '../../features/leave/presentation/screens/leave_list_screen.dart';
import '../../features/payroll/presentation/screens/payroll_detail_screen.dart';
import '../../features/payroll/presentation/screens/payroll_list_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/notification/presentation/screens/notification_screen.dart';

/// Central GoRouter with auth redirect and a stateful bottom-nav shell.
final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authControllerProvider);

  return GoRouter(
    initialLocation: '/home',
    redirect: (context, state) {
      final loggedIn = authState is AuthAuthenticated;
      final loggingIn = state.matchedLocation == '/login';

      if (!loggedIn) return loggingIn ? null : '/login';
      if (loggingIn) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),

      // ── Main shell (bottom nav) ─────────────────────
      StatefulShellRoute.indexedStack(
        builder: (_, __, navigationShell) =>
            HomeShell(navigationShell: navigationShell),
        branches: [
          // Home / dashboard
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/home',
              builder: (_, __) => const DashboardScreen(),
            ),
          ]),
          // Attendance
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/attendance',
              builder: (_, __) => const AttendanceScreen(),
              routes: [
                GoRoute(
                  path: 'team',
                  builder: (_, __) => const TeamAttendanceScreen(),
                ),
              ],
            ),
          ]),
          // Leave
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/leave',
              builder: (_, __) => const LeaveListScreen(),
              routes: [
                GoRoute(
                  path: 'approvals',
                  builder: (_, __) => const LeaveApprovalScreen(),
                ),
              ],
            ),
          ]),
          // Payroll
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/payroll',
              builder: (_, __) => const PayrollListScreen(),
              routes: [
                GoRoute(
                  path: 'detail/:payrollId',
                  builder: (_, state) => PayrollDetailScreen(
                    id: int.parse(state.pathParameters['payrollId']!),
                  ),
                ),
              ],
            ),
          ]),
          // Profile + everything else
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/profile',
              builder: (_, __) => const ProfileScreen(),
              routes: [
                GoRoute(
                  path: 'notifications',
                  builder: (_, __) => const NotificationScreen(),
                ),
                GoRoute(
                  path: 'employees',
                  builder: (_, __) => const EmployeeListScreen(),
                  routes: [
                    GoRoute(
                      path: 'detail',
                      builder: (_, state) => EmployeeDetailScreen(
                        employeeId: state.uri.queryParameters['id'],
                      ),
                    ),
                    GoRoute(
                      path: 'new',
                      builder: (_, __) => const EmployeeFormScreen(),
                    ),
                    GoRoute(
                      path: 'edit',
                      builder: (_, state) => EmployeeFormScreen(
                        employeeId: state.uri.queryParameters['id'],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ]),
        ],
      ),
    ],
  );
});
