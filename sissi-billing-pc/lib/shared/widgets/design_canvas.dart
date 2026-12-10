import 'package:flutter/material.dart';

/// Kanvas desain 1920 lebar yang diskalakan ke layar.
///
/// Monitor warnet beragam (1366×768 sampai 2560×1440). Layar kunci ditulis
/// untuk 1920 lebar lalu diskalakan seragam, jadi tata letaknya sama di semua
/// monitor. Latar [background] digambar penuh di luar skala.
class DesignCanvas extends StatelessWidget {
  const DesignCanvas({required this.child, this.background, super.key});

  static const designWidth = 1920.0;

  final Widget child;
  final Widget? background;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth || constraints.maxWidth == 0) {
          return child;
        }
        final scale = constraints.maxWidth / designWidth;
        final height = constraints.maxHeight / scale;
        final mq = MediaQuery.of(context);
        return Stack(
          fit: StackFit.expand,
          children: [
            ?background,
            FittedBox(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: designWidth,
                height: height,
                child: MediaQuery(
                  data: mq.copyWith(
                    size: Size(designWidth, height),
                    devicePixelRatio: mq.devicePixelRatio * scale,
                    textScaler: TextScaler.noScaling,
                  ),
                  child: child,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
