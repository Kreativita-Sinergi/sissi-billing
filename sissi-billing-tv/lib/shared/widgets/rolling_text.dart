import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';

/// Teks angka yang setiap karakternya bergulir halus saat berubah
/// (untuk hitung mundur/naik dan nominal).
class RollingText extends StatelessWidget {
  const RollingText(
    this.text, {
    required this.style,
    this.down = true,
    super.key,
  });

  final String text;
  final TextStyle style;

  /// Arah gulir: angka baru masuk dari atas (hitung mundur) atau bawah.
  final bool down;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.of(context, const Duration(milliseconds: 380));
    final chars = text.split('');
    // Digit lebar (mis. 04:48:06) mengecil bila tidak muat, bukan terpotong.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < chars.length; i++)
            ClipRect(
              child: AnimatedSwitcher(
                duration: duration,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) {
                  final incoming = child.key == ValueKey('$i-${chars[i]}');
                  final begin = Offset(
                    0,
                    (down ? -0.6 : 0.6) * (incoming ? 1 : -1),
                  );
                  return FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: begin,
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  );
                },
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.center,
                  children: [...previous, ?current],
                ),
                child: Text(
                  chars[i],
                  key: ValueKey('$i-${chars[i]}'),
                  style: style,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
