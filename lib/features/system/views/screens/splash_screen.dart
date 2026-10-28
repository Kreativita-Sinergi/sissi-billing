import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:sissi_billing_tv/core/theme/app_text.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/animated_backdrop.dart';
import 'package:sissi_billing_tv/shared/widgets/brand_logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final calm = Motion.reduced(context);
    Widget logo = const BrandLogo(height: 140);
    if (!calm) {
      logo = logo
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scaleXY(
            begin: 1,
            end: 1.04,
            duration: 1600.ms,
            curve: Curves.easeInOut,
          );
    }
    return Scaffold(
      body: AnimatedBackdrop(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              logo,
              const SizedBox(height: 56),
              const Text(
                'Menyambungkan ke server…',
                style: AppText.body,
              ).animate().fadeIn(duration: Motion.of(context, Motion.slow)),
            ],
          ),
        ),
      ),
    );
  }
}
