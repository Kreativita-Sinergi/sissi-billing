import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sissi_billing_pc/core/theme/app_colors.dart';
import 'package:sissi_billing_pc/core/utils/formatters.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';
import 'package:sissi_billing_pc/shared/motion.dart';

const tabular = [FontFeature.tabularFigures()];

/// Label kecil berbentuk pil (status, tarif).
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.label,
    required this.color,
    this.icon,
    this.scale = 1,
    super.key,
  });

  final String label;
  final Color color;
  final IconData? icon;
  final double scale;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 14 * scale,
        vertical: 6 * scale,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16 * scale, color: color),
            SizedBox(width: 6 * scale),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 14 * scale,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

Color linkColor(LinkStatus link) => switch (link) {
  LinkStatus.online => AppColors.running,
  LinkStatus.connecting => AppColors.paused,
  LinkStatus.offline => AppColors.ended,
};

String linkLabel(LinkStatus link) => switch (link) {
  LinkStatus.online => 'Tersambung',
  LinkStatus.connecting => 'Menyambung…',
  LinkStatus.offline => 'Offline',
};

/// Titik status koneksi.
class LinkDot extends StatelessWidget {
  const LinkDot({required this.link, this.size = 8, super.key});
  final LinkStatus link;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = linkColor(link);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: size),
        ],
      ),
    );
  }
}

/// Kode pasang 6 digit, satu kotak per digit.
class PairCodeDisplay extends StatelessWidget {
  const PairCodeDisplay({required this.code, super.key});
  final String code;

  @override
  Widget build(BuildContext context) {
    final calm = Motion.reduced(context);
    final digits = code.split('');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < digits.length; i++) ...[
          if (i == 3) const SizedBox(width: 32),
          Container(
                width: 120,
                height: 156,
                margin: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.orange.withValues(alpha: 0.7),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.orange.withValues(alpha: 0.25),
                      blurRadius: 40,
                    ),
                  ],
                ),
                child: Text(
                  digits[i],
                  style: const TextStyle(
                    fontSize: 104,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    fontFeatures: tabular,
                  ),
                ),
              )
              .animate(key: ValueKey('$code-$i'))
              .fadeIn(
                delay: calm ? Duration.zero : (90 * i).ms,
                duration: Motion.of(context, Motion.medium),
              )
              .slideY(begin: 0.25, curve: Motion.emphasized),
        ],
      ],
    );
  }
}

/// Tiga titik berdenyut: "menunggu".
class WaitingDots extends StatelessWidget {
  const WaitingDots({this.size = 14, super.key});
  final double size;

  @override
  Widget build(BuildContext context) {
    final calm = Motion.reduced(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Builder(
            builder: (context) {
              Widget dot = Container(
                width: size,
                height: size,
                margin: EdgeInsets.symmetric(horizontal: size / 3),
                decoration: const BoxDecoration(
                  color: AppColors.orange,
                  shape: BoxShape.circle,
                ),
              );
              if (!calm) {
                dot = dot
                    .animate(onPlay: (c) => c.repeat(), delay: (200 * i).ms)
                    .scaleXY(begin: 0.6, end: 1.2, duration: 500.ms)
                    .then()
                    .scaleXY(begin: 1.2, end: 0.6, duration: 500.ms)
                    .then(delay: 300.ms);
              }
              return dot;
            },
          ),
      ],
    );
  }
}

/// Satu baris "Label ........ Rp 12.000".
class MoneyRow extends StatelessWidget {
  const MoneyRow({
    required this.label,
    required this.amount,
    this.strong = false,
    this.fontSize = 15,
    super.key,
  });

  final String label;
  final int amount;
  final bool strong;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: fontSize * 0.25),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                color: strong ? AppColors.text : AppColors.textMuted,
              ),
            ),
          ),
          Text(
            formatRupiah(amount),
            style: TextStyle(
              fontSize: strong ? fontSize * 1.2 : fontSize,
              fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
              color: strong ? AppColors.orangeSoft : AppColors.text,
              fontFeatures: tabular,
            ),
          ),
        ],
      ),
    );
  }
}
