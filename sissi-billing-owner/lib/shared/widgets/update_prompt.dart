import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/update/app_update.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Memeriksa pembaruan saat aplikasi dibuka (dan kembali dibuka setelah lama
/// di latar), lalu menampilkan kartu "Versi baru" di atas [child].
class UpdatePrompt extends ConsumerStatefulWidget {
  const UpdatePrompt({required this.child, super.key});
  final Widget child;

  @override
  ConsumerState<UpdatePrompt> createState() => _UpdatePromptState();
}

class _UpdatePromptState extends ConsumerState<UpdatePrompt> {
  static const _recheck = Duration(hours: 6);
  late final AppLifecycleListener _life;
  DateTime _checked = DateTime.now();

  UpdateController get _ctrl => ref.read(updateProvider.notifier);

  @override
  void initState() {
    super.initState();
    Future.microtask(_ctrl.check);
    _life = AppLifecycleListener(onResume: _onResume);
  }

  void _onResume() {
    _ctrl.resumed();
    if (DateTime.now().difference(_checked) > _recheck) {
      _checked = DateTime.now();
      _ctrl.check();
    }
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final show = ref.watch(updateProvider.select((s) => s.prompt));
    return Stack(
      children: [
        widget.child,
        if (show) ...[
          const ModalBarrier(color: Color(0x80000000), dismissible: false),
          const Center(child: _UpdateCard()),
        ],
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
    final mb = info.size > 0
        ? ' · ${(info.size / 1048576).toStringAsFixed(0)} MB'
        : '';

    final (String message, Widget action) = switch (s.phase) {
      UpdatePhase.downloading => (
        'Mengunduh… ${(s.progress * 100).round()}%',
        const SizedBox.shrink(),
      ),
      UpdatePhase.ready => (
        'Unduhan selesai. Tekan "Instal" di layar Android untuk memasang.',
        AppButton(
          'Pasang',
          icon: Icons.install_mobile_rounded,
          expand: true,
          onPressed: ctrl.install,
        ),
      ),
      UpdatePhase.needsPermission => (
        'Izinkan "Instal aplikasi tak dikenal" untuk Sissi Billing di Setelan, '
            'lalu kembali ke sini.',
        AppButton(
          'Pasang',
          icon: Icons.install_mobile_rounded,
          expand: true,
          onPressed: ctrl.install,
        ),
      ),
      UpdatePhase.failed => (
        'Gagal mengunduh atau memasang. Periksa internet lalu coba lagi.',
        AppButton(
          'Coba lagi',
          icon: Icons.refresh_rounded,
          expand: true,
          onPressed: ctrl.download,
        ),
      ),
      _ => (
        info.notes.isEmpty ? 'Perbaikan dan fitur baru.' : info.notes,
        AppButton(
          'Perbarui sekarang',
          icon: Icons.download_rounded,
          expand: true,
          onPressed: ctrl.download,
        ),
      ),
    };

    return Padding(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const IconTile(Icons.system_update_rounded),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Versi baru tersedia', style: AppText.h2),
                          Text(
                            'Versi ${info.versionName}$mb',
                            style: AppText.sub,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  style: AppText.body.copyWith(color: AppColors.sub),
                ),
                if (s.phase == UpdatePhase.downloading) ...[
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: s.progress == 0 ? null : s.progress,
                      minHeight: 8,
                      color: AppColors.primary,
                      backgroundColor: AppColors.primaryLight,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                action,
                if (!info.force) ...[
                  const SizedBox(height: 6),
                  AppButton(
                    s.phase == UpdatePhase.downloading ? 'Batal' : 'Nanti',
                    kind: ButtonKind.ghost,
                    expand: true,
                    onPressed: ctrl.later,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
