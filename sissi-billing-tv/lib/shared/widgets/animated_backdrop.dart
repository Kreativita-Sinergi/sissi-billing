import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';

/// Latar arang dengan pendar warna yang bergerak pelan. [tint] berganti
/// mulus (mis. oranye saat idle, merah saat waktu habis).
class AnimatedBackdrop extends StatefulWidget {
  const AnimatedBackdrop({
    this.tint = AppColors.orange,
    this.intensity = 1,
    this.child,
    super.key,
  });

  final Color tint;
  final double intensity;
  final Widget? child;

  @override
  State<AnimatedBackdrop> createState() => _AnimatedBackdropState();
}

class _AnimatedBackdropState extends State<AnimatedBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 28),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _controller
        ..stop()
        ..value = 0.2;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: widget.tint),
      duration: Motion.of(context, Motion.slow),
      builder: (context, tint, child) => RepaintBoundary(
        child: CustomPaint(
          painter: _GlowPainter(
            _controller,
            tint ?? widget.tint,
            widget.intensity,
          ),
          child: child,
        ),
      ),
      child: widget.child ?? const SizedBox.expand(),
    );
  }
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.animation, this.tint, this.intensity)
    : super(repaint: animation);

  final Animation<double> animation;
  final Color tint;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.bgRaised, AppColors.bg],
        ).createShader(rect),
    );
    final t = animation.value * 2 * math.pi;
    final blobs = [
      (0.22 + 0.10 * math.sin(t), 0.28 + 0.08 * math.cos(t), 0.55, 0.30),
      (0.80 + 0.08 * math.cos(t * 2), 0.75 + 0.07 * math.sin(t), 0.50, 0.20),
      (
        0.55 + 0.12 * math.sin(t + 2),
        0.05 + 0.05 * math.cos(t * 2),
        0.35,
        0.12,
      ),
    ];
    for (final (x, y, r, alpha) in blobs) {
      final center = Offset(size.width * x, size.height * y);
      final radius = size.width * r;
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              tint.withValues(alpha: alpha * intensity),
              tint.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      old.tint != tint || old.intensity != intensity;
}
