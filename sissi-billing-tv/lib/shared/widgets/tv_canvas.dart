import 'package:flutter/material.dart';

/// Kanvas desain 1920 lebar yang diskalakan ke layar.
///
/// TV bisa melapor 1920×1080 logis (DPR 1.0) atau 960×540 (DPR 2.0). Semua
/// ukuran di aplikasi ditulis untuk 1920 lebar, lalu diskalakan seragam di
/// sini — tipografi 10-kaki tetap sama besar secara fisik di semua TV.
class TvCanvas extends StatelessWidget {
  const TvCanvas({required this.child, super.key});

  static const designWidth = 1920.0;

  final Widget child;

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
        return ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: FittedBox(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: designWidth,
              height: height,
              child: MediaQuery(
                data: mq.copyWith(
                  size: Size(designWidth, height),
                  devicePixelRatio: mq.devicePixelRatio * scale,
                  padding: mq.padding / scale,
                  viewPadding: mq.viewPadding / scale,
                  viewInsets: mq.viewInsets / scale,
                  textScaler: TextScaler.noScaling,
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
