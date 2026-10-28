import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';

abstract final class AppTheme {
  static const fontFamily = 'PlusJakartaSans';

  static ThemeData dark() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.orange,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppColors.orange,
          onPrimary: Colors.white,
          surface: AppColors.bgRaised,
          onSurface: AppColors.text,
          error: AppColors.ended,
        );
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.bg,
      canvasColor: AppColors.bg,
      // Fokus digambar sendiri oleh TvFocusable; matikan sorotan bawaan.
      focusColor: Colors.transparent,
      highlightColor: Colors.transparent,
      splashFactory: NoSplash.splashFactory,
      visualDensity: VisualDensity.standard,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: fontFamily,
        bodyColor: AppColors.text,
        displayColor: AppColors.text,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.bgRaised,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}
