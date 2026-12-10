import 'package:flutter/widgets.dart';

/// Durasi & kurva standar: hidup tapi tenang.
abstract final class Motion {
  static const fast = Duration(milliseconds: 160);
  static const medium = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 600);
  static const Curve ease = Curves.easeOutCubic;
  static const Curve emphasized = Curves.easeOutBack;

  /// Pengguna/TV meminta animasi dimatikan.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d] atau nol bila animasi dimatikan.
  static Duration of(BuildContext context, Duration d) =>
      reduced(context) ? Duration.zero : d;
}
