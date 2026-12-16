import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/payment/payment_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

/// Data URL dari isi berkas; null bila bukan PNG, JPG, atau WebP.
String? imageDataUrl(Uint8List b) {
  bool starts(List<int> sig, [int at = 0]) =>
      b.length >= at + sig.length &&
      [
        for (var i = 0; i < sig.length; i++) b[at + i] == sig[i],
      ].every((v) => v);
  final mime = starts([0x89, 0x50, 0x4e, 0x47])
      ? 'png'
      : starts([0xff, 0xd8, 0xff])
      ? 'jpeg'
      : starts('WEBP'.codeUnits, 8)
      ? 'webp'
      : null;
  return mime == null ? null : 'data:image/$mime;base64,${base64Encode(b)}';
}

/// Gambar QRIS statis rental; tampil di dialog bayar saat metode QRIS dipilih.
class QrisCard extends ConsumerStatefulWidget {
  const QrisCard({super.key});

  @override
  ConsumerState<QrisCard> createState() => _QrisCardState();
}

class _QrisCardState extends ConsumerState<QrisCard> {
  bool _busy = false;

  /// Null = hapus.
  Future<void> _save(String? image) async {
    setState(() => _busy = true);
    try {
      final api = ref.read(apiProvider);
      if (image == null) {
        await api.delete('/settings/qris');
        Toast.success('QRIS dihapus');
      } else {
        await api.put('/settings/qris', {'image': image});
        Toast.success(
          'QRIS disimpan',
          'Tampil di dialog bayar saat memilih QRIS.',
        );
      }
      if (!mounted) return;
      ref
        ..invalidate(qrisProvider)
        ..invalidate(settingsProvider);
    } on ApiException catch (e) {
      Toast.error('Gagal menyimpan QRIS', e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick() async {
    try {
      // Cukup 1000 px: ringan disimpan, QR tetap tajam saat dipindai.
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1000,
        maxHeight: 1000,
      );
      if (file == null) return;
      final url = imageDataUrl(await file.readAsBytes());
      if (!mounted) return;
      if (url == null) {
        Toast.error(
          'Gambar tidak bisa dipakai',
          'Pilih gambar PNG, JPG, atau WebP.',
        );
        return;
      }
      await _save(url);
    } on PlatformException {
      Toast.error('Gambar tidak bisa dipakai', 'Galeri tidak bisa dibuka.');
    }
  }

  Future<void> _remove() async {
    final ok = await confirm(
      context,
      title: 'Hapus gambar QRIS?',
      message:
          'Metode QRIS tetap bisa dipilih, tapi QR tidak tampil di dialog bayar.',
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (ok && mounted) await _save(null);
  }

  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(authProvider.select((s) => s.isOwner));
    return SectionCard(
      title: 'QRIS pembayaran',
      subtitle: 'Ditampilkan ke pelanggan saat bayar dengan QRIS',
      icon: Icons.qr_code_rounded,
      child: AsyncView(
        value: ref.watch(qrisProvider),
        onRetry: () => ref.invalidate(qrisProvider),
        builder: (q) {
          final image = dataUrlBytes(q.image);
          return Row(
            children: [
              Container(
                width: 104,
                height: 104,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: image == null
                    ? const Icon(
                        Icons.qr_code_rounded,
                        size: 40,
                        color: AppColors.muted,
                      )
                    : Image.memory(
                        image,
                        fit: BoxFit.contain,
                        semanticLabel: 'QRIS',
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      image == null ? 'Belum ada QRIS' : 'QRIS aktif',
                      style: AppText.bold,
                    ),
                    Text(
                      image == null
                          ? 'Upload gambar QRIS statis dari bank / e-wallet rental (PNG atau JPG).'
                          : q.updatedAt == null
                          ? 'Siap dipakai'
                          : 'Diperbarui ${Fmt.ago(q.updatedAt!)}',
                      style: AppText.sub,
                    ),
                    const SizedBox(height: 8),
                    if (owner)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          AppButton(
                            image == null ? 'Upload QRIS' : 'Ganti',
                            icon: Icons.add_photo_alternate_outlined,
                            kind: image == null
                                ? ButtonKind.primary
                                : ButtonKind.outline,
                            small: true,
                            loading: _busy,
                            onPressed: _pick,
                          ),
                          if (image != null)
                            AppButton(
                              'Hapus',
                              kind: ButtonKind.dangerSoft,
                              small: true,
                              onPressed: _busy ? null : _remove,
                            ),
                        ],
                      )
                    else
                      const Text(
                        'Hanya pemilik yang bisa mengganti QRIS.',
                        style: AppText.caption,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
