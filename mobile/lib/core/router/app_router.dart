import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/customer/shop_join_screen.dart';
import '../../features/customer/ticket_status_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/scanner/qr_scanner_screen.dart';
import '../../features/staff_auth/auth_provider.dart';
import '../../features/staff_auth/staff_login_screen.dart';
import '../../features/staff_auth/staff_onboarding_screen.dart';
import '../../features/staff_dashboard/staff_dashboard_screen.dart';
import '../../features/staff_qr/staff_qr_poster_screen.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void trigger() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<AuthState>(authProvider, (_, __) => refreshNotifier.trigger());
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      final location = state.matchedLocation;
      final isProtected =
          location == '/staff/dashboard' || location == '/staff/qr';

      if (isProtected && auth.isInitialized && !auth.isAuthenticated) {
        return '/staff/login';
      }
      if (location == '/staff/login' &&
          auth.isInitialized &&
          auth.isAuthenticated) {
        return '/staff/dashboard';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/scan',
        builder: (context, state) => const QrScannerScreen(),
      ),
      GoRoute(
        path: '/s/:slug',
        builder: (context, state) => ShopJoinScreen(
          slug: state.pathParameters['slug'] ?? '',
        ),
      ),
      GoRoute(
        path: '/t/:ticketUuid',
        builder: (context, state) => TicketStatusScreen(
          ticketUuid: state.pathParameters['ticketUuid'] ?? '',
        ),
      ),
      GoRoute(
        path: '/staff/login',
        builder: (context, state) => const StaffLoginScreen(),
      ),
      GoRoute(
        path: '/staff/register',
        builder: (context, state) => const StaffOnboardingScreen(),
      ),
      GoRoute(
        path: '/staff/dashboard',
        builder: (context, state) => const StaffDashboardScreen(),
      ),
      GoRoute(
        path: '/staff/qr',
        builder: (context, state) => const StaffQrPosterScreen(),
      ),
    ],
  );
});
