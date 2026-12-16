import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:sissi_billing_owner/app/nav.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/storage/local_store.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Pernah membuka shift dalam 30 hari terakhir.
final _hadShiftProvider = FutureProvider.autoDispose<bool>((ref) async {
  ref
    ..cacheFor()
    ..watch(refreshSignal('shifts'));
  final now = DateTime.now();
  final list = await ref
      .watch(apiProvider)
      .list(
        '/shifts',
        Shift.fromJson,
        params: {
          'from': Fmt.isoDate(DateTime(now.year, now.month, now.day - 30)),
          'to': Fmt.isoDate(now),
        },
      );
  return list.isNotEmpty;
});

typedef _Step = ({String title, String detail, String path, bool done});

/// "Mulai di sini" untuk rental baru — hilang sendiri begitu semua langkah
/// selesai.
class OnboardingCard extends ConsumerStatefulWidget {
  const OnboardingCard({super.key});

  @override
  ConsumerState<OnboardingCard> createState() => _OnboardingCardState();
}

class _OnboardingCardState extends ConsumerState<OnboardingCard> {
  late final String _key = () {
    final auth = ref.read(authProvider);
    return 'onboarding_hidden.${auth.tenant?.id ?? auth.user?.id}';
  }();
  late bool _hidden = ref.read(localStoreProvider).prefs.getBool(_key) ?? false;

  void _hide() => ref.read(localStoreProvider).prefs.setBool(_key, true);

  @override
  Widget build(BuildContext context) {
    if (_hidden) return const SizedBox.shrink();
    final rt = ref.watch(realtimeProvider);
    final devices = ref.watch(devicesProvider);
    final products = ref.watch(productsProvider);
    final settings = ref.watch(settingsProvider);
    final hadShift = ref.watch(_hadShiftProvider);
    if (!rt.loaded ||
        !devices.hasValue ||
        !products.hasValue ||
        !settings.hasValue ||
        !hadShift.hasValue) {
      return const SizedBox.shrink();
    }
    final steps = <_Step>[
      (
        title: 'Tambah stasiun',
        detail: 'Satu stasiun = satu TV & konsol. Tarif awal sudah disiapkan.',
        path: '/stasiun',
        done: rt.stations.isNotEmpty,
      ),
      (
        title: 'Pasangkan TV / PC',
        detail: 'Pasang aplikasi Sissi di TV, lalu masukkan kode 6 digitnya.',
        path: '/perangkat',
        done: devices.requireValue.any(
          (d) => d.stationId != null || d.pairedAt != null,
        ),
      ),
      (
        title: 'Tambah produk F&B',
        detail: 'Menu yang bisa dipesan pemain langsung dari TV.',
        path: '/produk',
        done: products.requireValue.isNotEmpty,
      ),
      (
        title: 'Upload QRIS',
        detail: 'Tampil di layar pembayaran supaya pelanggan bisa scan.',
        path: '/pengaturan',
        done: settings.requireValue.hasQris,
      ),
      (
        title: 'Buka shift',
        detail: 'Catat modal awal laci sebelum menerima pembayaran pertama.',
        path: '/shift',
        done:
            ref.watch(currentShiftProvider).value != null ||
            hadShift.requireValue,
      ),
    ];
    final done = steps.where((s) => s.done).length;
    if (done == steps.length) {
      // Selesai sekali = tidak muncul lagi walau nanti produk dihapus dsb.
      _hide();
      return const SizedBox.shrink();
    }
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Mulai di sini', style: AppText.title),
                    Text(
                      '$done dari ${steps.length} langkah selesai',
                      style: AppText.sub,
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  _hide();
                  setState(() => _hidden = true);
                },
                icon: const Icon(Icons.close_rounded, size: 20),
                tooltip: 'Sembunyikan panduan',
              ),
            ],
          ),
          if (isTablet(context))
            _TabletSteps(steps)
          else
            for (final s in steps)
              InkWell(
                onTap: s.done ? null : () => context.go(s.path),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        s.done
                            ? Icons.check_circle_rounded
                            : Icons.circle_outlined,
                        color: s.done
                            ? AppColors.success
                            : AppColors.lineStrong,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.title,
                              style: s.done
                                  ? AppText.sub.copyWith(
                                      decoration: TextDecoration.lineThrough,
                                    )
                                  : AppText.bold,
                            ),
                            if (!s.done) Text(s.detail, style: AppText.caption),
                          ],
                        ),
                      ),
                      if (!s.done)
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.muted,
                        ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

/// Tablet: yang belum selesai jadi kartu sejajar, yang sudah jadi label kecil.
class _TabletSteps extends StatelessWidget {
  const _TabletSteps(this.steps);
  final List<_Step> steps;

  @override
  Widget build(BuildContext context) {
    final todo = steps.where((s) => !s.done).toList();
    final done = steps.where((s) => s.done).toList();
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 12, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          ResponsiveGrid(
            minWidth: 220,
            maxColumns: todo.length.clamp(1, 3),
            equalHeight: true,
            children: [for (final s in todo) _TodoCard(s)],
          ),
          if (done.isNotEmpty)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in done)
                  Pill(s.title, tone: Tone.success, icon: Icons.check_rounded),
              ],
            ),
        ],
      ),
    );
  }
}

class _TodoCard extends StatelessWidget {
  const _TodoCard(this.s);
  final _Step s;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.primaryLight,
    borderRadius: BorderRadius.circular(14),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => context.go(s.path),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          spacing: 12,
          children: [
            Icon(
              navItems.firstWhere((n) => n.path == s.path).icon,
              color: AppColors.primary,
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.title, style: AppText.bold),
                  Text(
                    s.detail,
                    style: AppText.caption.copyWith(color: AppColors.sub),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
          ],
        ),
      ),
    ),
  );
}
