import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/domain/auth_state.dart';
import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/change_password_screen.dart';
import '../../features/auth/presentation/initial_setup_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/attendance/presentation/attendance_screen.dart';
import '../../features/bar/presentation/bar_screen.dart';
import '../../features/billing/presentation/billing_screen.dart';
import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/finance/presentation/finance_screen.dart';
import '../../features/guests/presentation/guests_screen.dart';
import '../../features/inventory/presentation/inventory_screen.dart';
import '../../features/kitchen/presentation/kitchen_screen.dart';
import '../../features/members/presentation/member_detail_screen.dart';
import '../../features/members/presentation/members_list_screen.dart';
import '../../features/payments/presentation/payments_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/administration/presentation/administration_screen.dart';
import '../../features/backup/presentation/backup_screen.dart';
import '../widgets/app_shell.dart';
import '../widgets/state_views.dart';

final goRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);

  return GoRouter(
    initialLocation: '/loading',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authAsync = ref.read(authControllerProvider);
      final location = state.matchedLocation;

      if (authAsync.isLoading) {
        return location == '/loading' ? null : '/loading';
      }

      if (authAsync.hasError) {
        return location == '/error' ? null : '/error';
      }

      final authState = authAsync.value!;

      switch (authState.status) {
        case AuthStatus.needsInitialSetup:
          return location == '/setup' ? null : '/setup';
        case AuthStatus.unauthenticated:
          return location == '/login' ? null : '/login';
        case AuthStatus.mustChangePassword:
          return location == '/change-password' ? null : '/change-password';
        case AuthStatus.authenticated:
          if (location == '/loading' ||
              location == '/error' ||
              location == '/setup' ||
              location == '/login' ||
              location == '/change-password' ||
              location == '/') {
            return '/dashboard';
          }
          if (location == '/backup' && !authState.isSuperAdmin) {
            return '/dashboard';
          }
          return null;
      }
    },
    routes: [
      GoRoute(
        path: '/loading',
        builder: (context, state) => const Scaffold(
          body: LoadingStateView(message: 'Initialising MESS...'),
        ),
      ),
      GoRoute(
        path: '/error',
        builder: (context, state) {
          final err = ref.read(authControllerProvider).error;
          return Scaffold(
            body: ErrorStateView(
              message: err?.toString() ?? 'Failed to initialise application.',
              onRetry: () => ref.invalidate(authControllerProvider),
            ),
          );
        },
      ),
      GoRoute(
        path: '/setup',
        builder: (context, state) => const InitialSetupScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/change-password',
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(
          currentLocation: state.matchedLocation,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/dashboard',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/members',
            builder: (context, state) => const MembersListScreen(),
          ),
          GoRoute(
            path: '/members/:id',
            builder: (context, state) => MemberDetailScreen(
              memberId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/guests',
            builder: (context, state) => const GuestsScreen(),
          ),
          GoRoute(
            path: '/attendance',
            builder: (context, state) => const AttendanceScreen(),
          ),
          GoRoute(
            path: '/kitchen',
            builder: (context, state) => const KitchenScreen(),
          ),
          GoRoute(
            path: '/inventory',
            builder: (context, state) => const InventoryScreen(),
          ),
          GoRoute(
            path: '/bar',
            builder: (context, state) => const BarScreen(),
          ),
          GoRoute(
            path: '/billing',
            builder: (context, state) => const BillingScreen(),
          ),
          GoRoute(
            path: '/payments',
            builder: (context, state) => const PaymentsScreen(),
          ),
          GoRoute(
            path: '/finance',
            builder: (context, state) => const FinanceScreen(),
          ),
          GoRoute(
            path: '/reports',
            builder: (context, state) => const ReportsScreen(),
          ),
          GoRoute(
            path: '/administration',
            builder: (context, state) => const AdministrationScreen(),
          ),
          GoRoute(
            path: '/backup',
            builder: (context, state) => const BackupScreen(),
          ),
        ],
      ),
    ],
  );
});

class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen<AsyncValue<AuthState>>(
      authControllerProvider,
      (_, _) => notifyListeners(),
    );
  }
}
