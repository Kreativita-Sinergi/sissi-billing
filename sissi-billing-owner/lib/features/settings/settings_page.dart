import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/network/server_address.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/sound.dart';
import 'package:sissi_billing_owner/core/storage/local_store.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/update/app_update.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/settings/change_password_sheet.dart';
import 'package:sissi_billing_owner/features/settings/cloud_sync_card.dart';
import 'package:sissi_billing_owner/features/settings/printer_card.dart';
import 'package:sissi_billing_owner/features/settings/qr_links_sheet.dart';
import 'package:sissi_billing_owner/features/settings/qris_card.dart';
import 'package:sissi_billing_owner/features/settings/settings_form.dart';
import 'package:sissi_billing_owner/features/settings/tv_background_card.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    return AsyncView(
      value: ref.watch(settingsProvider),
      onRetry: () => ref.invalidate(settingsProvider),
      // Bukan PageBody: ListView membuang isian form yang tergulir keluar.
      builder: (s) => RefreshIndicator(
        onRefresh: () {
          ref
            ..invalidate(qrisProvider)
            ..invalidate(tvBackgroundProvider)
            ..invalidate(_healthProvider);
          return ref.refresh(settingsProvider.future);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          // Tablet: kartu disusun dua kolom yang tingginya seimbang.
          child: LayoutBuilder(
            builder: (_, c) => Padding(
              padding: pagePadding(c.maxWidth),
              child: CardColumns(
                minWidth: 380,
                maxColumns: 2,
                children: [
                  SettingsForm(s, enabled: owner, key: ValueKey(s.updatedAt)),
                  const _QrLinksCard(),
                  const QrisCard(),
                  const TvBackgroundCard(),
                  const PrinterCard(),
                  const _PhoneCard(),
                  if (owner) const CloudSyncCard(),
                  const _AccountCard(),
                  const _AboutCard(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QrLinksCard extends StatelessWidget {
  const _QrLinksCard();

  @override
  Widget build(BuildContext context) => SectionCard(
    title: 'QR Meja & Link Booking',
    subtitle: 'Pelanggan pindai QR untuk memanggil kasir atau memesan.',
    icon: Icons.qr_code_rounded,
    child: AppButton(
      'Buka QR & link',
      icon: Icons.qr_code_2_rounded,
      kind: ButtonKind.outline,
      expand: true,
      onPressed: () => showSheet<void>(context, (_) => const QrLinksSheet()),
    ),
  );
}

class _AccountCard extends ConsumerWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    return SectionCard(
      title: 'Akun',
      icon: Icons.person_outline_rounded,
      child: Column(
        children: [
          InfoRow('Nama', auth.user?.name ?? '-'),
          InfoRow('Username', '@${auth.user?.username ?? '-'}'),
          InfoRow('Peran', auth.isOwner ? 'Pemilik' : 'Kasir'),
          const SizedBox(height: 10),
          AppButton(
            'Ganti password',
            icon: Icons.key_rounded,
            kind: ButtonKind.outline,
            expand: true,
            onPressed: () => showChangePassword(context),
          ),
          const SizedBox(height: 8),
          AppButton(
            'Keluar',
            icon: Icons.logout_rounded,
            kind: ButtonKind.outline,
            expand: true,
            onPressed: () async {
              final ok = await confirm(
                context,
                title: 'Keluar?',
                message:
                    'Sesi main di TV tetap berjalan. Login lagi kapan saja.',
                confirmLabel: 'Keluar',
              );
              if (ok && context.mounted) {
                await ref.read(authProvider.notifier).signOut();
              }
            },
          ),
        ],
      ),
    );
  }
}

/// Setelan yang hanya berlaku di HP / tablet ini (tidak dikirim ke server).
class _PhoneCard extends ConsumerStatefulWidget {
  const _PhoneCard();

  @override
  ConsumerState<_PhoneCard> createState() => _PhoneCardState();
}

class _PhoneCardState extends ConsumerState<_PhoneCard> {
  late bool _on = ref.read(localStoreProvider).soundEnabled;

  @override
  Widget build(BuildContext context) {
    final sound = ref.read(soundProvider);
    return SectionCard(
      title: 'HP / tablet ini',
      subtitle: 'Hanya berlaku di HP / tablet ini',
      icon: Icons.smartphone_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchRow(
            title: 'Bunyi notifikasi',
            subtitle:
                'Panggilan TV, sisa waktu, waktu habis, pembayaran. Berbunyi selama aplikasi terbuka.',
            value: _on,
            onChanged: (v) async {
              setState(() => _on = v);
              await ref.read(localStoreProvider).setSoundEnabled(on: v);
              if (v) sound.play(AppSound.success, force: true);
            },
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (s, label) in const [
                (AppSound.call, 'Panggilan'),
                (AppSound.warning, 'Sisa waktu'),
                (AppSound.timeup, 'Waktu habis'),
                (AppSound.success, 'Bayar'),
              ])
                ChoiceTag(
                  label,
                  icon: Icons.volume_up_outlined,
                  selected: false,
                  onTap: () => sound.play(s, force: true),
                ),
            ],
          ),
          if (!_on) ...[
            const SizedBox(height: 8),
            const Text(
              'Bunyi dimatikan. Contoh di atas tetap bisa diputar.',
              style: AppText.caption,
            ),
          ],
        ],
      ),
    );
  }
}

typedef _Health = ({String version, DateTime? time});

final _healthProvider = FutureProvider.autoDispose<_Health>((ref) async {
  final server = ref.watch(authProvider.select((s) => s.serverUrl));
  final res = await ref
      .watch(apiProvider)
      .dio
      .get<Map<String, dynamic>>('$server/health');
  final data = (res.data?['data'] as Map?)?.cast<String, dynamic>() ?? const {};
  return (
    version: data['version'] as String? ?? '-',
    time: DateTime.tryParse(data['server_time'] as String? ?? ''),
  );
});

final _appVersionProvider = FutureProvider.autoDispose<String>(
  (ref) async => (await PackageInfo.fromPlatform()).version,
);

class _CheckUpdateButton extends ConsumerStatefulWidget {
  const _CheckUpdateButton();

  @override
  ConsumerState<_CheckUpdateButton> createState() => _CheckUpdateButtonState();
}

class _CheckUpdateButtonState extends ConsumerState<_CheckUpdateButton> {
  bool _busy = false;

  Future<void> _check() async {
    setState(() => _busy = true);
    final res = await ref.read(updateProvider.notifier).check(manual: true);
    if (!mounted) return;
    setState(() => _busy = false);
    switch (res) {
      case CheckResult.upToDate:
        Toast.success('Sudah versi terbaru');
      case CheckResult.failed:
        Toast.error('Gagal memeriksa pembaruan', 'Periksa koneksi internet.');
      case CheckResult.available:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => AppButton(
    'Periksa pembaruan',
    icon: Icons.system_update_rounded,
    kind: ButtonKind.outline,
    expand: true,
    loading: _busy,
    onPressed: _check,
  );
}

class _AboutCard extends ConsumerWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final server = ref.watch(authProvider.select((s) => s.serverUrl));
    final connected = ref.watch(realtimeProvider.select((s) => s.connected));
    final health = ref.watch(_healthProvider);
    final time = health.value?.time;
    return SectionCard(
      title: 'Aplikasi & server',
      icon: Icons.dns_outlined,
      action: Pill(
        connected ? 'Live' : 'Terputus',
        tone: connected ? Tone.success : Tone.danger,
        dot: true,
      ),
      child: Column(
        children: [
          InfoRow(
            'Versi aplikasi',
            ref.watch(_appVersionProvider).value ?? '-',
          ),
          InfoRow('Server', displayServer(server)),
          InfoRow(
            'Versi server',
            health.value?.version ??
                (health.hasError ? 'Tidak terjangkau' : '…'),
          ),
          InfoRow('Jam server', time == null ? '-' : Fmt.dateTime(time)),
          const SizedBox(height: 12),
          const _CheckUpdateButton(),
        ],
      ),
    );
  }
}
