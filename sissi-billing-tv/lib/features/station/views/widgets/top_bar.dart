import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/device/controllers/live_session_provider.dart';
import 'package:sissi_billing_tv/shared/widgets/brand_logo.dart';

/// Logo + nama usaha di kiri, jam hidup di kanan.
class TopBar extends StatelessWidget {
  const TopBar({required this.businessName, super.key});
  final String businessName;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 96,
      child: Row(
        children: [
          const BrandLogo(height: 56),
          if (businessName.isNotEmpty) ...[
            const SizedBox(width: 28),
            Container(width: 2, height: 44, color: AppColors.outline),
            const SizedBox(width: 28),
            Expanded(
              child: Text(
                businessName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.titleSmall.copyWith(color: AppColors.textMuted),
              ),
            ),
          ] else
            const Spacer(),
          const SizedBox(width: 32),
          const LiveClock(),
        ],
      ),
    );
  }
}

/// Jam dinding mengikuti jam server.
class LiveClock extends ConsumerWidget {
  const LiveClock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(wallClockProvider);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          formatClock(now),
          style: const TextStyle(
            fontSize: 52,
            fontWeight: FontWeight.w800,
            height: 1,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          formatLongDate(now),
          style: AppText.label.copyWith(letterSpacing: 0.5),
        ),
      ],
    );
  }
}
