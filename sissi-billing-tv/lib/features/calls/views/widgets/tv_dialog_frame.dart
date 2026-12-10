import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';

/// Bingkai dialog layar penuh untuk remote: judul, petunjuk Kembali, isi.
class TvDialogFrame extends StatelessWidget {
  const TvDialogFrame({
    required this.icon,
    required this.title,
    required this.child,
    this.inset = const EdgeInsets.symmetric(horizontal: 80, vertical: 64),
    super.key,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final EdgeInsets inset;

  @override
  Widget build(BuildContext context) {
    return Dialog(
          insetPadding: inset,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(40),
            side: const BorderSide(color: AppColors.outline, width: 2),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(56, 44, 56, 44),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(icon, size: 52, color: AppColors.orange),
                    const SizedBox(width: 20),
                    Text(title, style: AppText.headline.copyWith(fontSize: 48)),
                    const Spacer(),
                    const Icon(
                      Icons.keyboard_return_rounded,
                      color: AppColors.textFaint,
                      size: 32,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Tekan KEMBALI untuk menutup',
                      style: AppText.body.copyWith(fontSize: 24),
                    ),
                  ],
                ),
                const SizedBox(height: 36),
                Expanded(child: child),
              ],
            ),
          ),
        )
        .animate()
        .fadeIn(duration: Motion.of(context, Motion.medium))
        .scaleXY(begin: 0.96, curve: Motion.ease);
  }
}
