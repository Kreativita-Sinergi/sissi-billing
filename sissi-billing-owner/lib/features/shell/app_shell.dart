import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/app/nav.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/realtime/realtime_bridge.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/features/settings/change_password_sheet.dart';
import 'package:sissi_billing_owner/features/shell/banners.dart';
import 'package:sissi_billing_owner/features/shell/calls_bell.dart';
import 'package:sissi_billing_owner/features/shell/side_menu.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';

/// Kerangka semua halaman: judul + lonceng panggilan, pita pemberitahuan, isi
/// halaman, dan menu (bawah di HP, samping di tablet).
class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.path, required this.child, super.key});
  final String path;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(authProvider).mustChangePassword) {
        showChangePassword(context, forced: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final path = widget.path;
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    final tabs = bottomTabs(owner: owner);
    final tab = tabs.indexWhere((t) => t.$1 == path);
    final item = navItems.where((n) => n.path == path).firstOrNull;
    final tablet = isTablet(context);
    // Keyboard di layar pendek: pita pemberitahuan memberi tempat ke isian.
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final cramped =
        keyboard > 0 && MediaQuery.sizeOf(context).height - keyboard < 480;
    // Di tablet semua halaman ada di menu samping, jadi tidak lewat "Lainnya".
    final fromMenu = tab < 0 && !tablet;
    final connected = ref.watch(realtimeProvider.select((s) => s.connected));
    final ended = ref.watch(realtimeProvider.select((s) => s.endedCount));
    final page = Scaffold(
      appBar: AppBar(
        titleSpacing: fromMenu
            ? 0
            : tablet
            ? 24
            : 16,
        toolbarHeight: tablet ? 68 : null,
        leading: fromMenu
            ? IconButton(
                onPressed: () => context.go('/menu'),
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: 'Kembali ke menu',
              )
            : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item?.label ?? 'Menu',
              style: AppText.h2.copyWith(fontSize: tablet ? 20 : 17),
            ),
            Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: connected ? AppColors.success : AppColors.danger,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  connected ? 'Live' : 'Menyambung…',
                  style: AppText.caption.copyWith(color: AppColors.sub),
                ),
              ],
            ),
          ],
        ),
        actions: [
          const CallsBell(),
          SizedBox(width: tablet ? 24 : 12),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(),
        ),
      ),
      body: Column(
        children: [
          if (!cramped) const ShellBanners(),
          // Batas semantik: tanpa ini lapisan rute halaman menyembunyikan menu
          // samping & pita pemberitahuan dari TalkBack.
          Expanded(
            key: const ValueKey('halaman'),
            child: Semantics(container: true, child: widget.child),
          ),
        ],
      ),
      bottomNavigationBar: tablet
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: NavigationBar(
                selectedIndex: fromMenu ? tabs.length - 1 : tab,
                onDestinationSelected: (i) => context.go(tabs[i].$1),
                destinations: [
                  for (final (p, label, icon) in tabs)
                    NavigationDestination(
                      label: label,
                      icon: Badge(
                        isLabelVisible: p == '/monitor' && ended > 0,
                        label: Text('$ended'),
                        backgroundColor: AppColors.danger,
                        child: Icon(icon),
                      ),
                    ),
                ],
              ),
            ),
    );
    return RealtimeBridge(
      child: PopScope(
        // Tombol kembali: halaman dari menu → menu → Beranda → keluar.
        canPop: path == '/',
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) context.go(fromMenu ? '/menu' : '/');
        },
        child: tablet
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SideMenu(path: path),
                  Expanded(child: page),
                ],
              )
            : page,
      ),
    );
  }
}
