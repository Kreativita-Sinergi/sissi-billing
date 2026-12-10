import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';

/// Panel permukaan gelap dengan tepi halus.
class GlassCard extends StatelessWidget {
  const GlassCard({
    required this.child,
    this.padding = const EdgeInsets.all(36),
    this.accent,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: (accent ?? AppColors.outline).withValues(alpha: 0.6),
          width: 2,
        ),
      ),
      child: child,
    );
  }
}
