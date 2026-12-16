import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/platform/native.dart';
import 'package:sissi_billing_owner/core/print/printer.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

/// Printer struk HP / tablet ini (tidak dikirim ke server).
class PrinterCard extends ConsumerStatefulWidget {
  const PrinterCard({super.key});

  @override
  ConsumerState<PrinterCard> createState() => _PrinterCardState();
}

class _PrinterCardState extends ConsumerState<PrinterCard> {
  bool _loading = false;
  bool _printing = false;

  Future<void> _choose() async {
    setState(() => _loading = true);
    try {
      final devices = await Native.bondedPrinters();
      if (!mounted) return;
      final picked = await showSheet<BtPrinter>(
        context,
        (_) => _DeviceSheet(devices),
      );
      if (picked == null || !mounted) return;
      await ref
          .read(printerProvider.notifier)
          .update(
            ref
                .read(printerProvider)
                .copyWith(name: picked.name, address: picked.address),
          );
      Toast.success('Printer dipilih', picked.name);
    } on PlatformException catch (e) {
      Toast.error('Gagal membuka daftar printer', printerError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _test() async {
    setState(() => _printing = true);
    await ref
        .read(printerProvider.notifier)
        .printTest(ref.read(settingsProvider).value);
    if (mounted) setState(() => _printing = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(printerProvider);
    final printer = ref.read(printerProvider.notifier);
    return SectionCard(
      title: 'Printer struk',
      subtitle: 'Hanya berlaku di HP / tablet ini',
      icon: Icons.print_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Field(
            label: 'Cara cetak',
            hint: switch (p.method) {
              PrintMethod.dialog =>
                'Memakai printer yang terpasang di HP (WiFi/USB) atau simpan PDF. Pilih ukuran kertas yang sama di dialog cetak.',
              PrintMethod.bluetooth =>
                'Pasangkan printer dulu di Setelan Bluetooth HP, lalu pilih di sini.',
              PrintMethod.rawbt =>
                'Pasang aplikasi RawBT dari Play Store dan pilih printer di sana. Cocok bila cetak Bluetooth langsung tidak berhasil.',
            },
            child: Segmented(
              value: p.method,
              options: const {
                PrintMethod.dialog: 'Dialog',
                PrintMethod.bluetooth: 'Bluetooth',
                PrintMethod.rawbt: 'RawBT',
              },
              onChanged: (v) => printer.update(p.copyWith(method: v)),
            ),
          ),
          if (p.method == PrintMethod.bluetooth)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.bluetooth_rounded, color: AppColors.sub),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      p.address.isEmpty ? 'Belum ada printer' : p.name,
                      style: AppText.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  AppButton(
                    p.address.isEmpty ? 'Pilih' : 'Ganti',
                    small: true,
                    kind: p.address.isEmpty
                        ? ButtonKind.primary
                        : ButtonKind.outline,
                    loading: _loading,
                    onPressed: _choose,
                  ),
                ],
              ),
            ),
          Field(
            label: 'Lebar kertas',
            child: Segmented(
              value: p.paper,
              options: const {58: '58 mm', 80: '80 mm'},
              onChanged: (v) => printer.update(p.copyWith(paper: v)),
            ),
          ),
          AppButton(
            'Tes cetak',
            icon: Icons.print_outlined,
            kind: ButtonKind.outline,
            loading: _printing,
            onPressed: p.method == PrintMethod.bluetooth && p.address.isEmpty
                ? null
                : _test,
            expand: true,
          ),
          const Text(
            'Kertas keluar tapi kosong? Balik gulungan kertasnya: kertas thermal hanya bisa tercetak di satu sisi.',
            style: AppText.sub,
          ),
        ],
      ),
    );
  }
}

class _DeviceSheet extends StatelessWidget {
  const _DeviceSheet(this.devices);
  final List<BtPrinter> devices;

  @override
  Widget build(BuildContext context) => AppSheet(
    title: 'Pilih printer',
    subtitle:
        'Perangkat Bluetooth yang sudah dipasangkan dengan HP / tablet ini.',
    icon: Icons.bluetooth_rounded,
    actions: [
      AppButton(
        'Buka Setelan Bluetooth',
        kind: ButtonKind.outline,
        onPressed: () async {
          Navigator.pop(context);
          await Native.openBluetoothSettings();
        },
      ),
    ],
    child: devices.isEmpty
        ? const EmptyState(
            icon: Icons.bluetooth_searching_rounded,
            title: 'Belum ada perangkat',
            message:
                'Nyalakan printer, pasangkan di Setelan Bluetooth HP, lalu kembali ke sini. PIN printer biasanya 0000 atau 1234.',
          )
        : Column(
            children: [
              for (final d in devices)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.print_outlined),
                  title: Text(d.name, style: AppText.bold),
                  subtitle: Text(d.address, style: AppText.caption),
                  onTap: () => Navigator.pop(context, d),
                ),
            ],
          ),
  );
}
