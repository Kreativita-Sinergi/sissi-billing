import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';

enum ButtonKind {
  primary(AppColors.primaryDark, Colors.white),
  dark(AppColors.charcoal, Colors.white),
  outline(Colors.white, AppColors.ink),
  soft(AppColors.primaryLight, AppColors.primaryDark),
  ghost(Colors.transparent, AppColors.sub),
  danger(AppColors.danger, Colors.white),
  dangerSoft(AppColors.dangerLight, AppColors.danger),
  success(AppColors.success, Colors.white);

  const ButtonKind(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

/// Tombol standar. `small` = 36 px untuk di dalam kartu; biasa = 46 px.
/// `onPressed: null` = nonaktif, `loading` = berputar & tidak bisa ditekan.
class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    required this.onPressed,
    this.icon,
    this.kind = ButtonKind.primary,
    this.small = false,
    this.loading = false,
    this.expand = false,
    super.key,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final ButtonKind kind;
  final bool small;
  final bool loading;

  /// Selebar induknya.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final size = small ? 13.0 : 14.5;
    final child = FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: kind.bg,
        foregroundColor: kind.fg,
        disabledBackgroundColor: kind == ButtonKind.ghost
            ? Colors.transparent
            : kind.bg.withValues(alpha: .45),
        disabledForegroundColor: kind.fg.withValues(alpha: .55),
        minimumSize: Size(small ? 36 : 46, small ? 36 : 46),
        padding: EdgeInsets.symmetric(horizontal: small ? 12 : 16),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(small ? 10 : 12),
          side: kind == ButtonKind.outline
              ? const BorderSide(color: AppColors.lineStrong)
              : BorderSide.none,
        ),
        textStyle: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: size,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (loading) ...[
            SizedBox.square(
              dimension: size + 2,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: kind.fg,
              ),
            ),
            const SizedBox(width: 8),
          ] else if (icon != null) ...[
            Icon(icon, size: size + 4),
            if (label.isNotEmpty) const SizedBox(width: 7),
          ],
          if (label.isNotEmpty)
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: child) : child;
  }
}
