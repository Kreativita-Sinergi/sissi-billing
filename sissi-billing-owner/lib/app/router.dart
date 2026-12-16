import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/app/nav.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/features/auth/login_page.dart';
import 'package:sissi_billing_owner/features/auth/platform_account_page.dart';
import 'package:sissi_billing_owner/features/auth/register_page.dart';
import 'package:sissi_billing_owner/features/bookings/bookings_page.dart';
import 'package:sissi_billing_owner/features/catalog/products_page.dart';
import 'package:sissi_billing_owner/features/catalog/stations_pricing_page.dart';
import 'package:sissi_billing_owner/features/dashboard/dashboard_page.dart';
import 'package:sissi_billing_owner/features/devices/devices_page.dart';
import 'package:sissi_billing_owner/features/members/members_page.dart';
import 'package:sissi_billing_owner/features/monitor/monitor_page.dart';
import 'package:sissi_billing_owner/features/pos/pos_page.dart';
import 'package:sissi_billing_owner/features/reports/reports_page.dart';
import 'package:sissi_billing_owner/features/settings/settings_page.dart';
import 'package:sissi_billing_owner/features/settings/users_page.dart';
import 'package:sissi_billing_owner/features/shell/app_shell.dart';
import 'package:sissi_billing_owner/features/shell/menu_page.dart';
import 'package:sissi_billing_owner/features/shift/shifts_page.dart';
import 'package:sissi_billing_owner/features/transactions/transactions_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // Login/keluar memasang ulang ProviderScope, jadi cukup dibaca saat pindah.
  final router = GoRouter(
    redirect: (_, state) {
      final auth = ref.read(authProvider);
      final path = state.uri.path;
      final public = path == '/masuk' || path == '/daftar';
      if (!auth.loggedIn) return public ? null : '/masuk';
      if (auth.isPlatformOnly) return path == '/admin' ? null : '/admin';
      if (public || path == '/admin') return '/';
      final item = navItems.where((n) => n.path == path).firstOrNull;
      return (item?.ownerOnly ?? false) && !auth.isOwner ? '/' : null;
    },
    onException: (_, _, router) => router.go('/'),
    routes: [
      GoRoute(path: '/masuk', builder: (_, _) => const LoginPage()),
      GoRoute(path: '/daftar', builder: (_, _) => const RegisterPage()),
      GoRoute(path: '/admin', builder: (_, _) => const PlatformAccountPage()),
      ShellRoute(
        builder: (_, state, child) =>
            AppShell(path: state.uri.path, child: child),
        routes: [
          for (final (path, page) in <(String, Widget)>[
            ('/', const DashboardPage()),
            ('/monitor', const MonitorPage()),
            ('/booking', const BookingsPage()),
            ('/pos', const PosPage()),
            ('/transaksi', const TransactionsPage()),
            ('/shift', const ShiftsPage()),
            ('/member', const MembersPage()),
            ('/stasiun', const StationsPricingPage()),
            ('/produk', const ProductsPage()),
            ('/perangkat', const DevicesPage()),
            ('/laporan', const ReportsPage()),
            ('/pengguna', const UsersPage()),
            ('/pengaturan', const SettingsPage()),
            ('/menu', const MenuPage()),
          ])
            GoRoute(
              path: path,
              pageBuilder: (_, state) => CustomTransitionPage(
                key: state.pageKey,
                transitionDuration: const Duration(milliseconds: 160),
                reverseTransitionDuration: Duration.zero,
                transitionsBuilder: (_, a, _, child) =>
                    FadeTransition(opacity: a, child: child),
                child: page,
              ),
            ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
