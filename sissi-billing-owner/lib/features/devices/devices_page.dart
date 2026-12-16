import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/features/devices/calls_history.dart';
import 'package:sissi_billing_owner/features/devices/device_cards.dart';
import 'package:sissi_billing_owner/features/devices/device_data.dart';
import 'package:sissi_billing_owner/features/devices/pair_sheet.dart';
import 'package:sissi_billing_owner/features/settings/qr_links_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';

/// Android TV & PC warnet yang terhubung, dipasangkan dengan kode di layarnya.
class DevicesPage extends ConsumerStatefulWidget {
  const DevicesPage({super.key});

  @override
  ConsumerState<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState extends ConsumerState<DevicesPage> {
  String kind = 'all';

  Future<void> reload() {
    ref.invalidate(devicesProvider);
    return Future.wait([
      ref.refresh(deviceEntriesProvider.future),
      ref.refresh(callHistoryProvider.future),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final entries = ref.watch(deviceEntriesProvider);
    final installed = entries.value?.any((e) => e.isPaired) ?? false;
    final hasPc = entries.value?.any((e) => e.isPc) ?? false;
    return PageBody(
      onRefresh: reload,
      children: [
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: AppButton(
                'QR Meja',
                icon: Icons.qr_code_2_rounded,
                kind: ButtonKind.outline,
                onPressed: () =>
                    showSheet<void>(context, (_) => const QrLinksSheet()),
              ),
            ),
            Expanded(
              child: AppButton(
                'Pasangkan',
                icon: Icons.link_rounded,
                onPressed: () =>
                    showSheet<void>(context, (_) => const PairSheet()),
              ),
            ),
          ],
        ),
        if (hasPc)
          Segmented(
            value: kind,
            options: const {'all': 'Semua', 'tv': 'TV', 'pc': 'PC'},
            onChanged: (v) => setState(() => kind = v),
          ),
        // Setelah ada yang terpasang, panduannya pindah ke bawah.
        if (!installed) const HowTo(),
        AsyncView(
          value: entries,
          onRetry: () => ref.invalidate(deviceEntriesProvider),
          builder: (all) => _list([
            for (final e in all)
              if (!hasPc || kind == 'all' || (kind == 'pc') == e.isPc) e,
          ]),
        ),
        SplitRow(
          children: [const CallsHistory(), if (installed) const HowTo()],
        ),
      ],
    );
  }

  Widget _list(List<DeviceEntry> entries) {
    if (entries.isEmpty) {
      return const EmptyState(
        icon: Icons.tv_rounded,
        title: 'Belum ada perangkat terdaftar',
        message:
            'Buka aplikasi Sissi Billing di Android TV atau PC warnet. Perangkat akan muncul di sini dengan kode pairing.',
      );
    }
    // Yang online (sedang menunggu di depan kasir) tampil duluan.
    final pending = [
      for (final online in [true, false])
        ...entries.where((e) => !e.isPaired && e.device.online == online),
    ];
    final paired = entries.where((e) => e.isPaired).toList()
      ..sort(
        (a, b) => _compareNames(a.device.stationName, b.device.stationName),
      );
    final online = paired.where((e) => e.device.online).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pending.isNotEmpty) ...[
          Text(
            'Menunggu dipasangkan (${pending.length})',
            style: AppText.title,
          ),
          const SizedBox(height: 10),
          ResponsiveGrid(children: [for (final e in pending) PendingCard(e)]),
          const SizedBox(height: 20),
        ],
        Text.rich(
          TextSpan(
            text: 'Terpasang (${paired.length})',
            children: [
              if (paired.isNotEmpty)
                TextSpan(text: '  · $online online', style: AppText.sub),
            ],
          ),
          style: AppText.title,
        ),
        const SizedBox(height: 10),
        if (paired.isEmpty)
          Text(
            'Belum ada perangkat yang dipasangkan ke stasiun.',
            style: AppText.sub.copyWith(color: AppColors.muted),
          )
        else
          ResponsiveGrid(
            minWidth: 320,
            children: [
              for (final e in paired) DeviceCard(e, key: ValueKey(e.device.id)),
            ],
          ),
      ],
    );
  }
}

/// "TV 2" sebelum "TV 10".
int _compareNames(String a, String b) {
  String key(String s) => s.toLowerCase().replaceAllMapped(
    RegExp(r'\d+'),
    (m) => m[0]!.padLeft(8, '0'),
  );
  return key(a).compareTo(key(b));
}
