import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/features/calls/controllers/call_controller.dart';
import 'package:sissi_billing_tv/features/calls/models/order_message.dart';
import 'package:sissi_billing_tv/features/calls/views/widgets/tv_dialog_frame.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/station/views/widgets/package_card.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_button.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_focusable.dart';

/// Pilih paket tambahan → panggilan `extend` ke kasir.
Future<void> showExtendDialog(
  BuildContext context,
  List<RentalPackage> packages,
  String consoleType,
) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.75),
    builder: (_) => _ExtendDialog(packages: packagesFor(packages, consoleType)),
  );
}

class _ExtendDialog extends ConsumerWidget {
  const _ExtendDialog({required this.packages});
  final List<RentalPackage> packages;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calls = ref.read(callControllerProvider.notifier);
    return TvDialogFrame(
      icon: Icons.more_time_rounded,
      title: 'Tambah Waktu',
      inset: const EdgeInsets.symmetric(horizontal: 200, vertical: 140),
      child: packages.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Belum ada paket untuk konsol ini.',
                    style: AppText.title,
                  ),
                  const SizedBox(height: 32),
                  TvButton(
                    label: 'Panggil Kasir',
                    icon: Icons.notifications_active_rounded,
                    primary: true,
                    autofocus: true,
                    onPressed: () async {
                      final ok = await calls.help();
                      if (ok && context.mounted) Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pilih paket, kasir akan menambahkan waktunya.',
                  style: AppText.body,
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: GridView.builder(
                    clipBehavior: Clip.none,
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 28,
                          crossAxisSpacing: 28,
                          childAspectRatio: 1.9,
                        ),
                    itemCount: packages.length,
                    itemBuilder: (context, i) => TvFocusable(
                      autofocus: i == 0,
                      onPressed: () async {
                        final ok = await calls.extend(packages[i]);
                        if (ok && context.mounted) Navigator.of(context).pop();
                      },
                      builder: (context, focused) =>
                          PackageCard(package: packages[i], focused: focused),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
