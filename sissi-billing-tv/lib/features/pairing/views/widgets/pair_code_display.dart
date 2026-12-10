import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';

/// Kode pasang 6 digit, satu kotak per digit dengan pendar oranye.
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
          if (i == 3) const SizedBox(width: 40),
          Container(
                width: 150,
                height: 196,
                margin: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: AppColors.orange.withValues(alpha: 0.7),
                    width: 3,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.orange.withValues(alpha: 0.28),
                      blurRadius: 48,
                    ),
                  ],
                ),
                child: Text(
                  digits[i],
                  style: const TextStyle(
                    fontSize: 136,
                    fontWeight: FontWeight.w800,
                    height: 1,
                    fontFeatures: [FontFeature.tabularFigures()],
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

/// Tiga titik yang berdenyut bergantian: "menunggu".
class WaitingDots extends StatelessWidget {
  const WaitingDots({super.key});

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
                width: 18,
                height: 18,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: const BoxDecoration(
                  color: AppColors.orange,
                  shape: BoxShape.circle,
                ),
              );
              if (!calm) {
                dot = dot
                    .animate(
                      onPlay: (c) => c.repeat(),
                      delay: (200 * i).ms,
                    )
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
