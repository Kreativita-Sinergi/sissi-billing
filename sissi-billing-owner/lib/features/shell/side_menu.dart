import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/app/nav.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/features/shell/menu_page.dart';
import 'package:sissi_billing_owner/shared/widgets/brand_logo.dart';

/// Menu samping tablet: lengkap dengan nama saat mendatar, ikon + nama singkat
/// saat tegak atau layarnya kecil.
class SideMenu extends ConsumerWidget {
  const SideMenu({required this.path, super.key});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final full = MediaQuery.sizeOf(context).width >= 1000;
    final auth = ref.watch(authProvider);
    final ended = ref.watch(realtimeProvider.select((s) => s.endedCount));
    final calls = ref.watch(realtimeProvider.select((s) => s.openCalls.length));
    final rental = ref.watch(settingsProvider).value?.businessName ?? '';
    final items = navItems.where((n) => auth.isOwner || !n.ownerOnly).toList();
    int badge(NavItem n) => switch (n.path) {
      '/monitor' => ended,
      '/perangkat' => calls,
      _ => 0,
    };
    return Material(
      color: Colors.white,
      child: Container(
        width: full ? 236 : 92,
        decoration: const BoxDecoration(
          border: Border(right: BorderSide(color: AppColors.line)),
        ),
        child: SafeArea(
          right: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: full
                    ? const EdgeInsets.fromLTRB(20, 16, 16, 10)
                    : const EdgeInsets.fromLTRB(12, 16, 12, 10),
                child: Column(
                  crossAxisAlignment: full
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.center,
                  spacing: 6,
                  children: [
                    BrandLogo(height: full ? 30 : 22),
                    if (full)
                      Text(
                        rental.isEmpty ? auth.tenant?.name ?? '' : rental,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(color: AppColors.sub),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  children: [
                    for (final (i, n) in items.indexed) ...[
                      if (i > 0 && items[i - 1].group != n.group)
                        full
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  8,
                                  0,
                                  3,
                                ),
                                child: Text(
                                  n.group.toUpperCase(),
                                  style: AppText.caption.copyWith(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: .8,
                                  ),
                                ),
                              )
                            : const Divider(height: 13),
                      _Item(
                        n,
                        full: full,
                        badge: badge(n),
                        selected: n.path == path,
                        onTap: () => context.go(n.path),
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(),
              _Account(full: full),
            ],
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(
    this.n, {
    required this.full,
    required this.badge,
    required this.selected,
    required this.onTap,
  });
  final NavItem n;
  final bool full;
  final int badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryDark : AppColors.sub;
    final icon = Icon(
      n.icon,
      size: 21,
      color: selected ? AppColors.primary : AppColors.sub,
    );
    final style = TextStyle(
      fontSize: full ? 13.5 : 10.5,
      height: 1.2,
      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
      color: color,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? AppColors.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: full
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7.5,
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        icon,
                        Expanded(
                          child: Text(
                            n.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: style,
                          ),
                        ),
                        if (badge > 0)
                          Badge(
                            label: Text('$badge'),
                            backgroundColor: AppColors.danger,
                          ),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 8,
                    ),
                    child: Column(
                      spacing: 4,
                      children: [
                        Badge(
                          isLabelVisible: badge > 0,
                          label: Text('$badge'),
                          backgroundColor: AppColors.danger,
                          child: icon,
                        ),
                        Text(
                          n.short,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style,
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Account extends ConsumerWidget {
  const _Account({required this.full});
  final bool full;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final name = auth.user?.name ?? '';
    final logout = IconButton(
      onPressed: () => confirmSignOut(context, ref),
      icon: const Icon(Icons.logout_rounded, size: 20, color: AppColors.danger),
      tooltip: 'Keluar',
    );
    if (!full) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Center(child: logout),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        spacing: 10,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: AppColors.charcoal,
            child: Text(
              name.characters.take(2).toString().toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bold.copyWith(fontSize: 13),
                ),
                Text(
                  auth.isOwner ? 'Pemilik' : 'Kasir',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          logout,
        ],
      ),
    );
  }
}
