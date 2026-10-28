import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';

/// Tombol remote yang dianggap "OK".
final Set<LogicalKeyboardKey> tvActivateKeys = {
  LogicalKeyboardKey.select,
  LogicalKeyboardKey.enter,
  LogicalKeyboardKey.numpadEnter,
  LogicalKeyboardKey.gameButtonA,
  LogicalKeyboardKey.space,
};

/// Bungkus elemen yang bisa dipilih dengan D-pad: border oranye, skala 1.05,
/// dan pendar saat fokus. OK/Enter/A memicu [onPressed]; sentuh/klik juga.
class TvFocusable extends StatefulWidget {
  const TvFocusable({
    required this.builder,
    this.onPressed,
    this.onFocusChange,
    this.focusNode,
    this.autofocus = false,
    this.enabled = true,
    this.radius = 24,
    this.focusScale = 1.05,
    this.glowColor = AppColors.orange,
    super.key,
  });

  // `focused` posisional agar pemanggil cukup menulis (context, focused).
  // ignore: avoid_positional_boolean_parameters
  final Widget Function(BuildContext context, bool focused) builder;
  final VoidCallback? onPressed;
  final ValueChanged<bool>? onFocusChange;
  final FocusNode? focusNode;
  final bool autofocus;
  final bool enabled;
  final double radius;
  final double focusScale;
  final Color glowColor;

  @override
  State<TvFocusable> createState() => _TvFocusableState();
}

class _TvFocusableState extends State<TvFocusable> {
  bool _focused = false;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent && tvActivateKeys.contains(event.logicalKey)) {
      widget.onPressed?.call();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, Motion.fast);
    final radius = BorderRadius.circular(widget.radius);
    return Focus(
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      canRequestFocus: widget.enabled,
      skipTraversal: !widget.enabled,
      onKeyEvent: _onKey,
      onFocusChange: (value) {
        setState(() => _focused = value);
        widget.onFocusChange?.call(value);
      },
      child: GestureDetector(
        onTap: widget.enabled ? widget.onPressed : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _focused ? widget.focusScale : 1,
          duration: duration,
          curve: Motion.ease,
          child: AnimatedContainer(
            duration: duration,
            curve: Motion.ease,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: _focused ? widget.glowColor : Colors.transparent,
                width: 4,
              ),
              boxShadow: [
                if (_focused)
                  BoxShadow(
                    color: widget.glowColor.withValues(alpha: 0.45),
                    blurRadius: 40,
                    spreadRadius: 2,
                  ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: widget.builder(context, _focused),
            ),
          ),
        ),
      ),
    );
  }
}
