import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/app/nav.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/stations.dart';
import 'package:sissi_billing_owner/core/utils/tenant_access.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

Future<void> confirmSignOut(BuildContext context, WidgetRef ref) async {
  final ok = await confirm(
    context,
    title: 'Keluar dari Sissi Billing?',
    message: 'Sesi main di TV tetap berjalan. Login lagi kapan saja.',
    confirmLabel: 'Keluar',
  );
  if (ok && context.mounted) await ref.read(authProvider.notifier).signOut();
}

/// Tab "Lainnya": kartu rental, semua menu, dan keluar.
class MenuPage extends ConsumerWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final name = ref.watch(settingsProvider).value?.businessName ?? '';
    final stations = ref
        .watch(realtimeProvider.select((s) => s.stations))
        .values
        .where((s) => s.isActive);
    final used = stations.where((s) => s.isOccupied).length;
    final calls = ref.watch(realtimeProvider.select((s) => s.openCalls.length));
    final tabPaths = bottomTabs(owner: auth.isOwner).map((t) => t.$1).toSet();
    final items = navItems.where(
      (n) => !tabPaths.contains(n.path) && (auth.isOwner || !n.ownerOnly),
    );
    final groups = <String, List<NavItem>>{};
    for (final n in items) {
      (groups[n.group] ??= []).add(n);
    }
    final userName = auth.user?.name ?? '';
    return PageBody(
      children: [
        AppCard(
          color: AppColors.charcoal,
          borderColor: AppColors.charcoal,
          child: Row(
            children: [
              const IconTile(Icons.storefront_outlined, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isEmpty ? auth.tenant?.name ?? 'Rental Anda' : name,
                      style: AppText.title.copyWith(color: Colors.white),
                    ),
                    Text(
                      '$used dari ${stations.length} stasiun terpakai',
                      style: AppText.sub.copyWith(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              if (auth.tenant != null) Pill(accessLabel(auth.tenant!)),
            ],
          ),
        ),
        for (final g in groups.entries)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  g.key.toUpperCase(),
                  style: AppText.caption.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: .8,
                  ),
                ),
              ),
              AppCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (i, n) in g.value.indexed) ...[
                      if (i > 0) const Divider(indent: 68),
                      ListTile(
                        onTap: () => context.go(n.path),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 2,
                        ),
                        leading: IconTile(n.icon),
                        title: Text(n.label, style: AppText.bold),
                        subtitle: Text(
                          n.subtitle,
                          style: AppText.caption.copyWith(color: AppColors.sub),
                        ),
                        trailing: n.path == '/perangkat' && calls > 0
                            ? Pill('$calls panggilan', tone: Tone.danger)
                            : const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.muted,
                              ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        AppCard(
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.charcoal,
                child: Text(
                  userName.characters.take(2).toString().toUpperCase(),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(userName, style: AppText.bold),
                    Text(
                      auth.isOwner ? 'Pemilik' : 'Kasir',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              AppButton(
                'Keluar',
                small: true,
                kind: ButtonKind.dangerSoft,
                icon: Icons.logout_rounded,
                onPressed: () => confirmSignOut(context, ref),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
