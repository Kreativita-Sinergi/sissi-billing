import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/devices/device_data.dart';
import 'package:sissi_billing_owner/features/devices/message_sheet.dart';
import 'package:sissi_billing_owner/features/devices/pair_sheet.dart';
import 'package:sissi_billing_owner/features/devices/tv_control_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

const _steps = [
  (
    Icons.download_rounded,
    'Instal',
    'TV: billing.sissi.id/tv\nPC warnet: billing.sissi.id/pc',
  ),
  (
    Icons.wifi_rounded,
    'Sambungkan',
    'TV & PC menemukan server otomatis di jaringan yang sama.',
  ),
  (
    Icons.link_rounded,
    'Pasangkan',
    'Masukkan 6 digit kode dari layar TV / layar kunci PC di sini.',
  ),
  (
    Icons.sports_esports_outlined,
    'Main',
    'Timer, peringatan, dan kunci layar berjalan otomatis.',
  ),
];

/// Langkah singkat memasang TV / PC baru.
class HowTo extends StatelessWidget {
  const HowTo({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppColors.charcoal,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
    ),
    child: ResponsiveGrid(
      minWidth: 200,
      children: [
        for (final (i, (icon, title, body)) in _steps.indexed)
          Row(
            spacing: 12,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: .2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 20, color: AppColors.primary),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${i + 1}. $title',
                      style: AppText.bold.copyWith(color: Colors.white),
                    ),
                    Text(
                      body,
                      style: AppText.caption.copyWith(
                        color: Colors.white.withValues(alpha: .7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

/// TV / PC yang belum dipasangkan. Yang sudah tidak tersambung tetap terdaftar
/// dengan kodenya; tampil redup supaya yang sedang menunggu mudah dikenali.
class PendingCard extends ConsumerWidget {
  const PendingCard(this.entry, {super.key});
  final DeviceEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = entry.device;
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    final model = d.model.isNotEmpty
        ? d.model
        : (entry.isPc ? 'Windows' : 'Android TV');
    return Opacity(
      opacity: d.online ? 1 : .6,
      child: AppCard(
        color: AppColors.peach,
        borderColor: AppColors.primarySoft,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kode pairing',
                    style: AppText.caption.copyWith(color: AppColors.sub),
                  ),
                  FittedBox(
                    child: Text(
                      d.pairCode ?? '------',
                      style: AppText.moneyBig.copyWith(
                        fontSize: 28,
                        letterSpacing: 4,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  Text(
                    '${entry.noun} · $model · ${d.online ? d.ipAddress : 'offline'}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(color: AppColors.sub),
                  ),
                ],
              ),
            ),
            if (!d.online && owner)
              IconButton(
                tooltip: 'Hapus kode lama',
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.danger,
                ),
                onPressed: () => confirmDevice(
                  context,
                  (api) => api.delete('/devices/${d.id}'),
                  'Kode ${d.pairCode ?? ''} dihapus',
                  title: 'Hapus kode ${d.pairCode ?? ''}?',
                  message:
                      '${entry.noun} ini sudah tidak tersambung (biasanya karena aplikasinya dipasang ulang). Bila menyala lagi, ia akan mendaftar ulang dengan kode baru.',
                  label: 'Hapus',
                  danger: true,
                ),
              ),
            const SizedBox(width: 6),
            AppButton(
              'Pasangkan',
              onPressed: () => showSheet<void>(
                context,
                (_) => PairSheet(code: d.pairCode),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// TV atau PC yang sudah terpasang ke stasiun.
class DeviceCard extends StatelessWidget {
  const DeviceCard(this.entry, {super.key});
  final DeviceEntry entry;

  @override
  Widget build(BuildContext context) {
    final d = entry.device;
    final pc = entry.isPc;
    final kindIcon = pc ? Icons.computer_rounded : Icons.tv_rounded;
    final host = pc ? d.specs?.hostname ?? '' : '';
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconTile(
                d.online ? kindIcon : Icons.wifi_off_rounded,
                tone: d.online ? Tone.success : Tone.danger,
                size: 46,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      d.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title,
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Pill(
                          d.online ? 'Online' : 'Offline',
                          tone: d.online ? Tone.success : Tone.danger,
                          dot: d.online,
                        ),
                        Pill(
                          d.stationName,
                          tone: Tone.primary,
                          icon: pc
                              ? Icons.computer_rounded
                              : Icons.sports_esports_outlined,
                        ),
                        Pill(entry.noun),
                      ],
                    ),
                  ],
                ),
              ),
              _DeviceMenu(entry),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                InfoRow(
                  pc ? 'Nama komputer' : 'Model',
                  host.isNotEmpty ? host : _or(d.model),
                  valueSize: 13,
                ),
                if (pc) ...[
                  InfoRow('Spesifikasi', entry.specsSummary, valueSize: 13),
                  if ((d.specs?.os ?? '').isNotEmpty)
                    InfoRow('Windows', d.specs!.os, valueSize: 13),
                ],
                InfoRow('Alamat IP', _or(d.ipAddress), valueSize: 13),
                InfoRow('Versi aplikasi', _or(d.appVersion), valueSize: 13),
                InfoRow(
                  'Terakhir terlihat',
                  d.online
                      ? 'Sekarang'
                      : d.lastSeenAt == null
                      ? '-'
                      : Fmt.ago(d.lastSeenAt!),
                  valueSize: 13,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (pc) _pcButtons(context) else _inputRow(context),
        ],
      ),
    );
  }

  static String _or(String v) => v.isEmpty ? '-' : v;

  Widget _pcButtons(BuildContext context) => Row(
    spacing: 8,
    children: [
      for (final (label, icon, command, kind) in const [
        ('Kunci', Icons.lock_outline_rounded, 'lock', ButtonKind.outline),
        ('Restart', Icons.restart_alt_rounded, 'restart', ButtonKind.outline),
        (
          'Matikan',
          Icons.power_settings_new_rounded,
          'shutdown',
          ButtonKind.dangerSoft,
        ),
      ])
        Expanded(
          child: AppButton(
            label,
            // Layar sempit: tulisannya didahulukan.
            icon: MediaQuery.sizeOf(context).width < 390 ? null : icon,
            kind: kind,
            small: true,
            onPressed: entry.device.online
                ? () => sendPcCommand(context, entry.device, command)
                : null,
          ),
        ),
    ],
  );

  /// Port HDMI PlayStation langsung terlihat & bisa diubah dari kartu.
  Widget _inputRow(BuildContext context) => Material(
    color: AppColors.peach,
    borderRadius: BorderRadius.circular(12),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => openTvControl(context, entry),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 11, 6, 11),
        child: Row(
          children: [
            const Icon(
              Icons.settings_input_hdmi_rounded,
              size: 18,
              color: AppColors.primary,
            ),
            const SizedBox(width: 8),
            Text(
              'Input PlayStation',
              style: AppText.sub.copyWith(fontSize: 12.5),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                entry.inputLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: AppText.bold.copyWith(fontSize: 12.5),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: AppColors.primary),
          ],
        ),
      ),
    ),
  );
}

class _DeviceMenu extends ConsumerWidget {
  const _DeviceMenu(this.entry);
  final DeviceEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = entry.device;
    final noun = entry.noun;
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    void pc(String command) => sendPcCommand(context, d, command);
    final items = <(String, IconData, VoidCallback, bool)>[
      (
        'Kenali $noun (nama tampil di layar)',
        Icons.remove_red_eye_outlined,
        () => runDevice(
          context,
          (api) => api.post('/devices/${d.id}/identify'),
          'Layar $noun sedang menampilkan namanya',
        ),
        false,
      ),
      if (entry.isPc) ...[
        (
          'Kunci layar sekarang',
          Icons.lock_outline_rounded,
          () => pc('lock'),
          false,
        ),
        (
          'Buka untuk perawatan',
          Icons.lock_open_rounded,
          () => pc('unlock'),
          false,
        ),
        (
          'Keluar akun Windows',
          Icons.logout_rounded,
          () => pc('logoff'),
          false,
        ),
        ('Restart PC', Icons.restart_alt_rounded, () => pc('restart'), false),
        (
          'Matikan PC',
          Icons.power_settings_new_rounded,
          () => pc('shutdown'),
          true,
        ),
      ] else
        (
          'Atur input & kontrol TV',
          Icons.settings_input_hdmi_rounded,
          () => openTvControl(context, entry),
          false,
        ),
      (
        'Kirim pesan',
        Icons.chat_outlined,
        () => showSheet<void>(context, (_) => MessageSheet(device: d)),
        false,
      ),
      (
        'Ganti nama / stasiun',
        Icons.edit_outlined,
        () => showSheet<void>(context, (_) => PairSheet(device: d)),
        false,
      ),
      (
        'Lepas dari stasiun',
        Icons.link_off_rounded,
        () => confirmDevice(
          context,
          (api) => api.post('/devices/${d.id}/unpair'),
          '${d.name} dilepas dari stasiun',
          title: 'Lepas ${d.name}?',
          message:
              '$noun kembali ke layar kode pairing. Sesi yang berjalan di stasiunnya tidak terpengaruh.',
          label: 'Lepas',
        ),
        false,
      ),
      if (owner)
        (
          'Hapus perangkat',
          Icons.delete_outline_rounded,
          () => confirmDevice(
            context,
            (api) => api.delete('/devices/${d.id}'),
            '${d.name} dihapus',
            title: 'Hapus ${d.name}?',
            message:
                'Token $noun dicabut. $noun harus mendaftar ulang dari awal.',
            label: 'Hapus',
            danger: true,
          ),
          true,
        ),
    ];
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Menu ${d.name}',
      icon: const Icon(Icons.more_vert_rounded, color: AppColors.sub),
      constraints: const BoxConstraints(maxWidth: 320),
      onSelected: (run) => run(),
      itemBuilder: (_) => [
        for (final (label, icon, run, danger) in items)
          PopupMenuItem(
            value: run,
            child: Row(
              spacing: 12,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: danger ? AppColors.danger : AppColors.sub,
                ),
                Flexible(
                  child: Text(
                    label,
                    style: AppText.body.copyWith(
                      color: danger ? AppColors.danger : AppColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
