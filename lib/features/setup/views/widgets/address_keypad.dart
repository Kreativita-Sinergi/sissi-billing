import 'package:flutter/material.dart';
import 'package:sissi_billing_tv/core/theme/app_colors.dart';
import 'package:sissi_billing_tv/shared/motion/motion.dart';
import 'package:sissi_billing_tv/shared/widgets/tv_focusable.dart';

/// Papan angka di layar untuk mengetik `IP:port` dengan D-pad.
class AddressKeypad extends StatelessWidget {
  const AddressKeypad({
    required this.onKey,
    required this.onBackspace,
    required this.onClear,
    super.key,
  });

  final ValueChanged<String> onKey;
  final VoidCallback onBackspace;
  final VoidCallback onClear;

  static const _rows = [
    ['1', '2', '3', '⌫'],
    ['4', '5', '6', 'C'],
    ['7', '8', '9', ':'],
    ['.', '0', ':8080'],
  ];

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      policy: WidgetOrderTraversalPolicy(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final row in _rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final key in row)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: _Key(
                        label: key,
                        onPressed: switch (key) {
                          '⌫' => onBackspace,
                          'C' => onClear,
                          _ => () => onKey(key),
                        },
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final special = label == '⌫' || label == 'C';
    return TvFocusable(
      radius: 20,
      focusScale: 1.08,
      onPressed: onPressed,
      builder: (context, focused) => AnimatedContainer(
        duration: Motion.of(context, Motion.fast),
        width: label.length > 2 ? 240 : 112,
        height: 80,
        alignment: Alignment.center,
        color: focused
            ? AppColors.orange
            : (special ? AppColors.surfaceHigh : AppColors.surface),
        child: label == '⌫'
            ? const Icon(Icons.backspace_rounded, size: 36)
            : Text(
                label,
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  color: special && !focused ? AppColors.orange : Colors.white,
                ),
              ),
      ),
    );
  }
}
