import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';

/// Kartu paket: nama, durasi, harga. [focused] dipakai bila kartunya bisa
/// dipilih (dialog Tambah Waktu).
class PackageCard extends StatelessWidget {
  const PackageCard({required this.package, this.focused = false, super.key});

  final RentalPackage package;
  final bool focused;

  bool get _nameIsDuration {
    String norm(String v) => v.toLowerCase().replaceAll(' ', '');
    return norm(package.name) == norm(formatMinutes(package.durationMinutes));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Motion.of(context, Motion.fast),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: focused
            ? AppColors.surfaceHigh
            : AppColors.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.outline.withValues(alpha: 0.6),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // "1 Jam" yang sama dengan durasinya cukup ditulis sekali.
          if (!_nameIsDuration)
            Row(
              children: [
                const Icon(
                  Icons.timer_outlined,
                  color: AppColors.orange,
                  size: 30,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    formatMinutes(package.durationMinutes),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body.copyWith(
                      color: AppColors.orange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          if (!_nameIsDuration) const SizedBox(height: 8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_nameIsDuration) ...[
                  const Icon(
                    Icons.timer_outlined,
                    color: AppColors.orange,
                    size: 34,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    package.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.titleSmall.copyWith(
                      fontSize: _nameIsDuration ? 36 : 30,
                    ),
                  ),
                ),
              ],
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRupiah(package.price),
              style: AppText.money.copyWith(
                fontSize: 36,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
