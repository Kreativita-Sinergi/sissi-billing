import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';

/// Nada warna komponen: latar lembut + warna teks/ikon.
enum Tone {
  primary(AppColors.primaryLight, AppColors.primaryDark),
  success(AppColors.successLight, AppColors.success),
  warning(AppColors.warningLight, AppColors.warningText),
  danger(AppColors.dangerLight, AppColors.danger),
  info(AppColors.infoLight, AppColors.info),
  purple(AppColors.lilac, AppColors.purple),
  teal(AppColors.mint, AppColors.teal),
  neutral(AppColors.surfaceAlt, AppColors.sub),
  dark(AppColors.charcoal, Colors.white);

  const Tone(this.bg, this.fg);
  final Color bg;
  final Color fg;
}

/// Label kecil berwarna.
class Pill extends StatelessWidget {
  const Pill(
    this.label, {
    this.tone = Tone.neutral,
    this.dot = false,
    this.icon,
    super.key,
  });
  final String label;
  final Tone tone;
  final bool dot;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
    decoration: BoxDecoration(
      color: tone.bg,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dot) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: tone.fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        if (icon != null) ...[
          Icon(icon, size: 13, color: tone.fg),
          const SizedBox(width: 4),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              height: 1.25,
              fontWeight: FontWeight.w700,
              color: tone.fg,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Kotak ikon berwarna lembut.
class IconTile extends StatelessWidget {
  const IconTile(
    this.icon, {
    this.tone = Tone.primary,
    this.size = 40,
    super.key,
  });
  final IconData icon;
  final Tone tone;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: tone.bg,
      borderRadius: BorderRadius.circular(size * .3),
    ),
    child: Icon(
      icon,
      size: size * .5,
      color: tone == Tone.primary ? AppColors.primary : tone.fg,
    ),
  );
}

/// Kotak pesan berwarna di dalam dialog / halaman.
class NoticeBox extends StatelessWidget {
  const NoticeBox(this.text, {this.tone = Tone.info, this.icon, super.key});
  final String text;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    decoration: BoxDecoration(
      color: tone.bg,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 18, color: tone.fg),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w600,
              color: tone.fg,
            ),
          ),
        ),
      ],
    ),
  );
}
