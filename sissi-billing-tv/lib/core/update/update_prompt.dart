import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/core/update/app_update.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

/// Memeriksa pembaruan saat aplikasi dibuka lalu tiap 6 jam (aplikasi TV
/// jarang ditutup), dan menawarkannya hanya saat stasiun tidak sedang dipakai.
/// Pembaruan wajib menutupi seluruh layar ("Perbarui untuk melanjutkan").
class UpdatePrompt extends ConsumerStatefulWidget {
  const UpdatePrompt({required this.child, super.key});
  final Widget child;

  @override
  ConsumerState<UpdatePrompt> createState() => _UpdatePromptState();
}

class _UpdatePromptState extends ConsumerState<UpdatePrompt> {
  late final AppLifecycleListener _life;
  Timer? _timer;

  UpdateController get _ctrl => ref.read(updateProvider.notifier);

  @override
  void initState() {
    super.initState();
    // Biarkan aplikasi tersambung dulu.
    _timer = Timer(const Duration(seconds: 20), () {
      _ctrl.check();
      _timer = Timer.periodic(const Duration(hours: 6), (_) => _ctrl.check());
    });
    _life = AppLifecycleListener(onResume: _ctrl.resumed);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prompt = ref.watch(updateProvider.select((s) => s.prompt));
    final force = ref.watch(
      updateProvider.select((s) => s.info?.force ?? false),
    );
    final status = ref.watch(
      deviceControllerProvider.select((s) => s.device?.station?.status),
    );
    // Jangan ganggu pelanggan yang sedang main.
    final busy =
        status == StationStatus.running ||
        status == StationStatus.paused ||
        status == StationStatus.ended;
    final show = prompt && !busy;
    return Stack(
      children: [
        ExcludeFocus(excluding: show, child: widget.child),
        if (show)
          Positioned.fill(
            child: ColoredBox(
              color: force ? AppColors.bg : const Color(0xC0000000),
              child: const _UpdateCard(),
            ),
          ),
      ],
    );
  }
}

class _UpdateCard extends ConsumerWidget {
  const _UpdateCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(updateProvider);
    final ctrl = ref.read(updateProvider.notifier);
    final info = s.info!;
    final notes = info.noteList;

    final left = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.system_update_rounded,
          size: 64,
          color: AppColors.orange,
        ),
        const SizedBox(height: 24),
        Text(
          info.force ? 'Perbarui untuk melanjutkan' : 'Versi baru tersedia',
          style: AppText.headline,
        ),
        const SizedBox(height: 16),
        Text(
          info.force
              ? 'Versi yang terpasang sudah tidak didukung. Perbarui ke versi '
                    '${info.versionName} agar billing tetap berjalan.'
              : 'Perbarui ke versi ${info.versionName} untuk mendapat '
                    'perbaikan dan fitur terbaru.',
          style: AppText.body,
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 14,
          runSpacing: 14,
          children: [
            _Chip(
              s.installedName.isEmpty
                  ? 'Terbaru ${info.versionName}'
                  : 'Terpasang ${s.installedName} · '
                        'Terbaru ${info.versionName}',
            ),
            if (info.size > 0) _Chip(formatMb(info.size)),
          ],
        ),
        const SizedBox(height: 40),
        ..._status(s),
        const SizedBox(height: 32),
        _Actions(s, ctrl),
      ],
    );

    final right = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Yang baru', style: AppText.titleSmall),
        const SizedBox(height: 20),
        // Layar TV tidak bisa digulir dengan remote: cukup enam poin.
        for (final n
            in (notes.isEmpty ? ['Perbaikan dan peningkatan kinerja.'] : notes)
                .take(6))
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(0, 14, 18, 0),
                  child: CircleAvatar(
                    radius: 5,
                    backgroundColor: AppColors.orange,
                  ),
                ),
                Expanded(
                  child: Text(
                    n,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body,
                  ),
                ),
              ],
            ),
          ),
      ],
    );

    return Focus(
      // Tombol KEMBALI = "Nanti".
      onKeyEvent: (_, e) {
        if (e is KeyDownEvent &&
            (e.logicalKey == LogicalKeyboardKey.goBack ||
                e.logicalKey == LogicalKeyboardKey.escape) &&
            !info.force) {
          ctrl.later();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Center(
        child:
            Container(
                  width: 1560,
                  padding: const EdgeInsets.fromLTRB(72, 64, 72, 64),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(40),
                    border: Border.all(color: AppColors.outline, width: 2),
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 11, child: left),
                        const SizedBox(width: 72),
                        Expanded(flex: 9, child: right),
                      ],
                    ),
                  ),
                )
                .animate()
                .fadeIn(duration: Motion.of(context, Motion.medium))
                .scaleXY(begin: 0.96, curve: Motion.ease),
      ),
    );
  }

  /// Bilah kemajuan dan keterangan di atas tombol.
  List<Widget> _status(UpdateState s) {
    final info = s.info!;
    Widget note(String text, {Color? color}) => Text(
      text,
      style: AppText.body.copyWith(color: color),
    );
    return switch (s.phase) {
      UpdatePhase.downloading => [
        _Bar(s.total > 0 && s.received > 0 ? s.progress : null),
        const SizedBox(height: 16),
        note(
          s.total > 0
              ? '${formatMb(s.received)} dari ${formatMb(s.total)} · '
                    '${(s.progress * 100).floor()}%'
              : 'Mengunduh…',
        ),
      ],
      UpdatePhase.verifying => [
        const _Bar(null),
        const SizedBox(height: 16),
        note('Memeriksa keaslian berkas…'),
      ],
      UpdatePhase.ready when s.installing => [
        note(
          'Android melanjutkan pemasangan. Pilih "Instal" di layar sistem; '
          'aplikasi terbuka lagi setelah terpasang.',
        ),
      ],
      UpdatePhase.ready => [
        note(
          'Berkas sudah diperiksa. Lanjutkan untuk memasang versi '
          '${info.versionName}.',
        ),
      ],
      UpdatePhase.needsPermission => [
        note(
          'Izinkan "Instal aplikasi tak dikenal" untuk Sissi Billing di '
          'Setelan, lalu tekan KEMBALI ke sini.',
        ),
      ],
      UpdatePhase.failed => [
        note(switch (s.failure) {
          UpdateFailure.corrupt =>
            'Berkas unduhan rusak atau tidak cocok. Unduh ulang.',
          UpdateFailure.install =>
            'Layar pemasangan Android tidak bisa dibuka. Coba lagi.',
          _ => 'Unduhan gagal. Periksa internet lalu coba lagi.',
        }, color: AppColors.ended),
      ],
      _ => const [],
    };
  }
}

class _Actions extends StatelessWidget {
  const _Actions(this.s, this.ctrl);
  final UpdateState s;
  final UpdateController ctrl;

  @override
  Widget build(BuildContext context) {
    final busy =
        s.phase == UpdatePhase.downloading || s.phase == UpdatePhase.verifying;
    final (
      String? label,
      IconData icon,
      VoidCallback? onPressed,
    ) = switch (s.phase) {
      UpdatePhase.downloading || UpdatePhase.verifying => (
        null,
        Icons.download_rounded,
        null,
      ),
      UpdatePhase.ready || UpdatePhase.needsPermission => (
        s.installing ? 'Memasang…' : 'Pasang sekarang',
        Icons.install_mobile_rounded,
        ctrl.install,
      ),
      UpdatePhase.failed => ('Coba lagi', Icons.refresh_rounded, ctrl.download),
      _ => ('Unduh pembaruan', Icons.download_rounded, ctrl.download),
    };
    final second = busy
        ? ('Batal', s.phase == UpdatePhase.downloading ? ctrl.cancel : null)
        : s.info!.force
        ? null
        : ('Nanti', ctrl.later);
    return Wrap(
      spacing: 24,
      runSpacing: 20,
      children: [
        if (label != null)
          TvButton(
            key: ValueKey('main-${s.phase}-${s.installing}'),
            label: label,
            icon: icon,
            primary: true,
            busy: s.installing,
            autofocus: true,
            onPressed: onPressed,
          ),
        if (second != null)
          TvButton(
            // Dipasang ulang supaya dapat fokus saat tombol utama hilang
            // (sedang mengunduh).
            key: ValueKey('second-${label == null}'),
            label: second.$1,
            autofocus: label == null,
            onPressed: second.$2,
          ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
    decoration: BoxDecoration(
      color: AppColors.surfaceHigh,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      text,
      style: AppText.body.copyWith(fontSize: 24, color: AppColors.text),
    ),
  );
}

class _Bar extends StatelessWidget {
  const _Bar(this.value);

  /// `null` = belum diketahui (berputar).
  final double? value;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: LinearProgressIndicator(
      value: value,
      minHeight: 16,
      color: AppColors.orange,
      backgroundColor: AppColors.surfaceHigh,
    ),
  );
}
