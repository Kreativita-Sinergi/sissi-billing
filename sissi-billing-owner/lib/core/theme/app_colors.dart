import 'package:flutter/material.dart';

/// Palet Sissi — sama dengan token warna di `sissi-billing-web/src/index.css`.
abstract final class AppColors {
  static const primary = Color(0xFFF1702C);

  /// Teks oranye di latar terang & latar tombol berteks putih (≥ 4,5:1).
  static const primaryDark = Color(0xFFC2410C);
  static const primaryDeep = Color(0xFF9A3412);
  static const primaryLight = Color(0xFFFFF1E8);
  static const primarySoft = Color(0xFFFFE3D1);
  static const charcoal = Color(0xFF292E31);
  static const charcoalDeep = Color(0xFF1C2023);

  static const peach = Color(0xFFFFF3EA);
  static const mint = Color(0xFFE7F7F0);
  static const sky = Color(0xFFE8F1FF);
  static const lilac = Color(0xFFF1ECFE);
  static const amber = Color(0xFFFFF7E0);
  static const rose = Color(0xFFFDEDED);

  static const success = Color(0xFF137537);
  static const successLight = Color(0xFFEAF8EF);
  static const warning = Color(0xFFE59E0B);
  static const warningLight = Color(0xFFFFF6DF);

  /// Teks di atas [warningLight].
  static const warningDark = Color(0xFF7A4E0E);
  static const danger = Color(0xFFC81E1E);
  static const dangerLight = Color(0xFFFEF0F0);
  static const info = Color(0xFF2563EB);
  static const infoLight = Color(0xFFEAF1FF);
  static const purple = Color(0xFF7C3AED);
  static const teal = Color(0xFF0F766E);

  static const page = Color(0xFFF7F5F3);
  static const surfaceAlt = Color(0xFFF3F1EE);
  static const line = Color(0xFFEAE6E1);
  static const lineStrong = Color(0xFFD9D3CC);
  static const muted = Color(0xFF6F6A65);
  static const sub = Color(0xFF6B6661);
  static const ink = Color(0xFF292E31);

  // Teks di atas warna muda.
  static const warningText = Color(0xFF8A5A12);
  static const infoDark = Color(0xFF1E4E8C);

  // Warna grafik selain warna di atas.
  static const chartTeal = Color(0xFF0EA5A4);
  static const chartAmber = Color(0xFFE5A50B);
  static const chartPink = Color(0xFFDB2777);
}
