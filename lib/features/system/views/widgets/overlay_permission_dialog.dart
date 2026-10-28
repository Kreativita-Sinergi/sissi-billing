import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/features/system/controllers/system_controller.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';

/// Penjelasan sekali-tampil sebelum membuka pengaturan "Tampilkan di atas
/// aplikasi lain".
Future<void> showOverlayPermissionDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.7),
    builder: (_) => const _OverlayPermissionDialog(),
  );
}

class _OverlayPermissionDialog extends ConsumerWidget {
  const _OverlayPermissionDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prompt = ref.read(overlayPromptProvider.notifier);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          prompt.later();
          Navigator.of(context).pop();
        }
      },
      child: Dialog(
        insetPadding: const EdgeInsets.all(120),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(40),
          side: const BorderSide(color: AppColors.outline, width: 2),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Padding(
            padding: const EdgeInsets.all(64),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.layers_rounded,
                  size: 88,
                  color: AppColors.orange,
                ),
                const SizedBox(height: 28),
                const Text(
                  'Izinkan tampil di atas game',
                  style: AppText.headline,
                ),
                const SizedBox(height: 20),
                Text(
                  'Sissi Billing perlu izin "Tampilkan di atas aplikasi lain" '
                  'agar layar Waktu Habis bisa muncul di atas game saat '
                  'PlayStation sedang dimainkan.',
                  style: AppText.body.copyWith(fontSize: 32),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Di layar berikutnya, pilih Sissi Billing lalu aktifkan izinnya. '
                  'Setelah itu tekan Kembali.',
                  style: AppText.body,
                ),
                const SizedBox(height: 48),
                Row(
                  children: [
                    TvButton(
                      label: 'Buka Pengaturan',
                      icon: Icons.settings_rounded,
                      primary: true,
                      autofocus: true,
                      onPressed: () {
                        Navigator.of(context).pop();
                        prompt.allow();
                      },
                    ),
                    const SizedBox(width: 24),
                    TvButton(
                      label: 'Nanti Saja',
                      onPressed: () {
                        Navigator.of(context).pop();
                        prompt.later();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
