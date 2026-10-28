import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';

/// Skala tipografi 10-kaki. Ukuran dalam satuan kanvas desain 1920×1080
/// (lihat `TvCanvas`), jadi tampil sama besar di TV DPR 1.0 maupun 2.0.
abstract final class AppText {
  static const _tabular = [FontFeature.tabularFigures()];

  static const hero = TextStyle(
    fontSize: 148,
    fontWeight: FontWeight.w800,
    height: 1,
    letterSpacing: -2,
    color: AppColors.text,
    fontFeatures: _tabular,
  );
  static const display = TextStyle(
    fontSize: 96,
    fontWeight: FontWeight.w800,
    height: 1.05,
    letterSpacing: -1.5,
    color: AppColors.text,
  );
  static const headline = TextStyle(
    fontSize: 56,
    fontWeight: FontWeight.w800,
    height: 1.1,
    color: AppColors.text,
  );
  static const title = TextStyle(
    fontSize: 40,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.text,
  );
  static const titleSmall = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w700,
    height: 1.2,
    color: AppColors.text,
  );
  static const body = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: AppColors.textMuted,
  );
  static const bodyStrong = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 1.35,
    color: AppColors.text,
  );
  static const label = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    letterSpacing: 2,
    color: AppColors.textFaint,
  );
  static const money = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
    fontFeatures: _tabular,
  );
}
