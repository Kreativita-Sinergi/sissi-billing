import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';

/// Latar arang dengan pendar warna yang bergerak pelan. [tint] berganti
/// mulus (mis. oranye saat idle, merah saat waktu habis).
///
/// Bila [image] diisi (background pilihan rental), gambar itu menggantikan
/// latar arang, digelapkan [dim] persen, dan pendarnya dibuat lebih lembut
/// supaya warna status tetap terasa tanpa menutupi gambar.
class AnimatedBackdrop extends StatefulWidget {
  const AnimatedBackdrop({
    this.tint = AppColors.orange,
    this.intensity = 1,
    this.image,
    this.dim = 0,
    this.child,
    super.key,
  });

  final Color tint;
  final double intensity;
  final ImageProvider? image;

  /// Persen lapisan gelap di atas [image] (0–100).
  final int dim;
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
    final image = widget.image;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Lapisan gambar terpisah: animasi pendar tidak menggambar ulang foto.
        RepaintBoundary(
          child: AnimatedSwitcher(
            duration: Motion.of(context, Motion.slow),
            child: image == null
                ? const SizedBox.expand(key: ValueKey('none'))
                : _BackgroundImage(
                    key: ValueKey(image),
                    image: image,
                    dim: widget.dim,
                  ),
          ),
        ),
        TweenAnimationBuilder<Color?>(
          tween: ColorTween(end: widget.tint),
          duration: Motion.of(context, Motion.slow),
          builder: (context, tint, _) => RepaintBoundary(
            child: CustomPaint(
              painter: _GlowPainter(
                _controller,
                tint ?? widget.tint,
                image == null ? widget.intensity : widget.intensity * 0.55,
                base: image == null,
              ),
            ),
          ),
        ),
        widget.child ?? const SizedBox.expand(),
      ],
    );
  }
}

class _BackgroundImage extends StatelessWidget {
  const _BackgroundImage({
    required this.image,
    required this.dim,
    super.key,
  });

  final ImageProvider image;
  final int dim;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: AppColors.bg),
      Image(
        image: image,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        // Gambar rusak: tetap latar arang.
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
      ColoredBox(
        color: AppColors.bg.withValues(alpha: dim.clamp(0, 100) / 100),
      ),
    ],
  );
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.animation, this.tint, this.intensity, {this.base = true})
    : super(repaint: animation);

  final Animation<double> animation;
  final Color tint;
  final double intensity;

  /// Gambar latar arang; false bila ada gambar background di bawahnya.
  final bool base;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (base) {
      canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.bgRaised, AppColors.bg],
          ).createShader(rect),
      );
    }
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
      old.tint != tint || old.intensity != intensity || old.base != base;
}
