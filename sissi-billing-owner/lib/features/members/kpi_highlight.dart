import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';

/// KPI utama bergradasi oranye.
class KpiHighlight extends StatelessWidget {
  const KpiHighlight({
    required this.label,
    required this.value,
    required this.icon,
    this.hint,
    super.key,
  });
  final String label;
  final String value;
  final IconData icon;
  final String? hint;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.primaryDark, AppColors.primaryDeep],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppText.sub.copyWith(color: Colors.white)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: AppText.moneyBig.copyWith(color: Colors.white),
                ),
              ),
              if (hint != null)
                Text(
                  hint!,
                  style: AppText.caption.copyWith(color: Colors.white),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Kartu berdampingan dengan tinggi yang sama.
class EqualRow extends StatelessWidget {
  const EqualRow({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [for (final c in children) Expanded(child: c)],
    ),
  );
}
