import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';

/// Cincin progres melingkar dengan pendar yang berdenyut pelan. Saat
/// [urgent] warnanya merah dan denyutnya lebih cepat.
class CountdownRing extends StatelessWidget {
  const CountdownRing({
    required this.progress,
    required this.color,
    required this.child,
    this.size = 660,
    this.urgent = false,
    this.pulsing = true,
    super.key,
  });

  /// 0..1 bagian yang terisi.
  final double progress;
  final Color color;
  final Widget child;
  final double size;
  final bool urgent;
  final bool pulsing;

  @override
  Widget build(BuildContext context) {
    final calm = Motion.reduced(context);
    Widget halo = Container(
      width: size * 0.92,
      height: size * 0.92,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: urgent ? 0.5 : 0.28),
            blurRadius: urgent ? 120 : 90,
            spreadRadius: urgent ? 10 : 0,
          ),
        ],
      ),
    );
    if (!calm && pulsing) {
      final period = urgent ? 700.ms : 2400.ms;
      halo = halo
          .animate(
            key: ValueKey(urgent),
            onPlay: (c) => c.repeat(reverse: true),
          )
          .scaleXY(
            begin: 0.96,
            end: 1.04,
            duration: period,
            curve: Curves.easeInOut,
          )
          .fade(begin: 0.6, end: 1, duration: period);
    }

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          halo,
          TweenAnimationBuilder<double>(
            tween: Tween(end: progress.clamp(0, 1)),
            duration: Motion.of(context, const Duration(milliseconds: 900)),
            builder: (context, value, _) => TweenAnimationBuilder<Color?>(
              tween: ColorTween(end: color),
              duration: Motion.of(context, Motion.slow),
              builder: (context, c, _) => CustomPaint(
                size: Size.square(size),
                painter: _RingPainter(value, c ?? color),
              ),
            ),
          ),
          Container(
            width: size - 90,
            height: size - 90,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [AppColors.surface, AppColors.bgRaised],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress, this.color);
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 26.0;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: size.width / 2 - stroke,
    );
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppColors.outline.withValues(alpha: 0.45),
    );
    if (progress <= 0) return;
    final sweep = 2 * math.pi * progress;
    final shader = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: 3 * math.pi / 2,
      colors: [Color.lerp(color, Colors.white, 0.35)!, color],
      transform: const GradientRotation(-math.pi / 2),
    ).createShader(rect);
    // Pendar di bawah busur.
    canvas
      ..drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 14
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      )
      ..drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..shader = shader,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color;
}
