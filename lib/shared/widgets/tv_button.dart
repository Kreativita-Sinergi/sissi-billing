import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_focusable.dart';

/// Tombol besar untuk remote. Saat fokus berubah menjadi oranye penuh.
class TvButton extends StatelessWidget {
  const TvButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.autofocus = false,
    this.focusNode,
    this.primary = false,
    this.busy = false,
    this.compact = false,
    this.expand = false,
    super.key,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool autofocus;
  final FocusNode? focusNode;

  /// Aksi utama layar: ikon & teks oranye saat tidak fokus.
  final bool primary;
  final bool busy;
  final bool compact;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final height = compact ? 76.0 : 96.0;
    final font = compact ? 26.0 : 30.0;
    return TvFocusable(
      autofocus: autofocus,
      focusNode: focusNode,
      enabled: onPressed != null,
      radius: height / 2,
      onPressed: busy ? null : onPressed,
      builder: (context, focused) {
        final fg = focused
            ? Colors.white
            : (primary ? AppColors.orange : AppColors.text);
        return AnimatedContainer(
          duration: Motion.of(context, Motion.fast),
          height: height,
          padding: EdgeInsets.symmetric(horizontal: compact ? 32 : 44),
          decoration: BoxDecoration(
            gradient: focused
                ? const LinearGradient(
                    colors: [AppColors.orangeSoft, AppColors.orange],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: focused ? null : AppColors.surfaceHigh,
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy)
                SizedBox.square(
                  dimension: font,
                  child: CircularProgressIndicator(strokeWidth: 3, color: fg),
                )
              else if (icon != null)
                Icon(icon, size: font + 8, color: fg),
              if (icon != null || busy) SizedBox(width: compact ? 14 : 18),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: font,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
