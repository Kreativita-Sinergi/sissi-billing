import 'package:flutter/material.dart';

/// Palet Sissi untuk layar TV (selalu gelap — layar ruang keluarga).
abstract final class AppColors {
  static const orange = Color(0xFFF1702C);
  static const orangeSoft = Color(0xFFFF9A5C);
  static const charcoal = Color(0xFF292E31);

  static const bg = Color(0xFF14171A);
  static const bgRaised = Color(0xFF1C2024);
  static const surface = Color(0xFF22272C);
  static const surfaceHigh = Color(0xFF2B3137);
  static const outline = Color(0xFF3A4148);

  static const Color text = Colors.white;
  static const textMuted = Color(0xFFB4BCC4);
  static const textFaint = Color(0xFF7D868F);

  // Status stasiun
  static const running = Color(0xFF34D399);
  static const paused = Color(0xFFFBBF24);
  static const ended = Color(0xFFEF4444);
  static const Color idle = orange;
}
