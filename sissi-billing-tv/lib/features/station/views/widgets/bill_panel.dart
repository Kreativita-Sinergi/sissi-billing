import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/core/utils/formatters.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/live_session.dart';
import 'package:sissi_billing_tv/shared/widgets/glass_card.dart';
import 'package:sissi_billing_tv/shared/widgets/rolling_text.dart';

/// Tagihan berjalan: sewa + pesanan F&B + total.
class BillPanel extends StatelessWidget {
  const BillPanel({
    required this.live,
    this.packages = const [],
    this.maxOrders = 5,
    super.key,
  });

  final LiveSession live;
  final List<RentalPackage> packages;
  final int maxOrders;

  @override
  Widget build(BuildContext context) {
    final session = live.session;
    final orders = session.orders;
    final shown = orders.length > maxOrders
        ? orders.sublist(orders.length - maxOrders)
        : orders;
    final hidden = orders.length - shown.length;
    final rentalLabel = live.isPackage
        ? 'Sewa · ${session.rentalLabel(packages)}'
        : 'Sewa · argo ${live.isRunning ? '(perkiraan)' : ''}'.trim();

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.orange,
                size: 36,
              ),
              const SizedBox(width: 14),
              const Text('Tagihan', style: AppText.titleSmall),
              const Spacer(),
              if (session.number.isNotEmpty)
                Text(
                  session.number,
                  style: AppText.label.copyWith(letterSpacing: 1),
                ),
            ],
          ),
          const SizedBox(height: 24),
          _Line(label: rentalLabel, amount: live.rentalAmount),
          if (shown.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (hidden > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '+$hidden pesanan sebelumnya',
                  style: AppText.body.copyWith(fontSize: 22),
                ),
              ),
            for (final o in shown)
              _Line(
                label: '${o.qty}× ${o.productName}',
                amount: o.subtotal,
                muted: true,
              ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Divider(color: AppColors.outline, thickness: 2, height: 2),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'TOTAL',
                style: AppText.label.copyWith(color: AppColors.textMuted),
              ),
              const Spacer(),
              RollingText(
                formatRupiah(live.totalAmount),
                down: false,
                style: AppText.headline.copyWith(
                  color: AppColors.orange,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (session.prepaid) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                session.settled
                    ? 'LUNAS · dibayar di muka'
                    : 'Kurang ${formatRupiah(session.amountDue ?? 0)}',
                style: AppText.label.copyWith(
                  color: session.settled ? AppColors.running : AppColors.paused,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.amount, this.muted = false});
  final String label;
  final int amount;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final style = muted ? AppText.body : AppText.bodyStrong;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          const SizedBox(width: 16),
          Text(
            formatRupiah(amount),
            style: AppText.money.copyWith(color: style.color),
          ),
        ],
      ),
    );
  }
}
