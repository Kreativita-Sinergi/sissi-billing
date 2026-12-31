import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';

/// Label + isian + petunjuk/galat.
class Field extends StatelessWidget {
  const Field({
    required this.label,
    required this.child,
    this.hint,
    this.error,
    super.key,
  });
  final String label;
  final Widget child;
  final String? hint;
  final String? error;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
      const SizedBox(height: 6),
      child,
      if ((error ?? hint) != null) ...[
        const SizedBox(height: 4),
        Text(
          error ?? hint!,
          style: TextStyle(
            fontSize: 12.5,
            height: 1.35,
            fontWeight: error != null ? FontWeight.w600 : FontWeight.w500,
            color: error != null ? AppColors.danger : AppColors.muted,
          ),
        ),
      ],
    ],
  );
}

/// Isian teks. Pakai `initial` + `onChanged` (tanpa controller sendiri) atau
/// `controller` bila isinya perlu diubah dari luar.
class AppInput extends StatelessWidget {
  const AppInput({
    this.controller,
    this.initial,
    this.onChanged,
    this.hint,
    this.icon,
    this.suffix,
    this.keyboard,
    this.obscure = false,
    this.maxLines = 1,
    this.maxLength,
    this.autofocus = false,
    this.enabled = true,
    this.digitsOnly = false,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
    this.capitalization = TextCapitalization.none,
    super.key,
  });
  final TextEditingController? controller;
  final String? initial;
  final ValueChanged<String>? onChanged;
  final String? hint;
  final IconData? icon;
  final Widget? suffix;
  final TextInputType? keyboard;
  final bool obscure;
  final int maxLines;
  final int? maxLength;
  final bool autofocus;
  final bool enabled;
  final bool digitsOnly;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;
  final TextCapitalization capitalization;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    initialValue: controller == null ? initial : null,
    onChanged: onChanged,
    obscureText: obscure,
    maxLines: maxLines,
    maxLength: maxLength,
    autofocus: autofocus,
    enabled: enabled,
    keyboardType: digitsOnly
        ? TextInputType.number
        : keyboard ?? (maxLines > 1 ? TextInputType.multiline : null),
    inputFormatters: [if (digitsOnly) FilteringTextInputFormatter.digitsOnly],
    textInputAction: textInputAction,
    onFieldSubmitted: onSubmitted,
    autofillHints: autofillHints,
    textCapitalization: capitalization,
    style: const TextStyle(
      fontSize: 14.5,
      fontWeight: FontWeight.w500,
      color: AppColors.ink,
    ),
    decoration: InputDecoration(
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon, size: 20),
      suffixIcon: suffix,
      counterText: '',
    ),
  );
}

/// Isian rupiah: tampil "15.000", nilai berupa angka. Mengikuti [value] bila
/// diubah dari luar (mis. tombol nominal cepat).
class MoneyInput extends StatefulWidget {
  const MoneyInput({
    required this.value,
    required this.onChanged,
    this.autofocus = false,
    this.enabled = true,
    this.hint = '0',
    super.key,
  });
  final int value;
  final ValueChanged<int> onChanged;
  final bool autofocus;
  final bool enabled;
  final String hint;

  @override
  State<MoneyInput> createState() => _MoneyInputState();
}

class _MoneyInputState extends State<MoneyInput> {
  late final _c = TextEditingController(text: _text(widget.value));

  static String _text(int v) => v == 0 ? '' : Fmt.number(v);
  static int _parse(String s) =>
      int.tryParse(s.replaceAll(RegExp(r'\D'), '')) ?? 0;

  @override
  void didUpdateWidget(MoneyInput old) {
    super.didUpdateWidget(old);
    if (_parse(_c.text) != widget.value) _c.text = _text(widget.value);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _c,
    autofocus: widget.autofocus,
    enabled: widget.enabled,
    keyboardType: TextInputType.number,
    inputFormatters: [
      LengthLimitingTextInputFormatter(15),
      TextInputFormatter.withFunction((_, next) {
        final t = _text(_parse(next.text));
        return TextEditingValue(
          text: t,
          selection: TextSelection.collapsed(offset: t.length),
        );
      }),
    ],
    onChanged: (s) => widget.onChanged(_parse(s)),
    style: const TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: AppColors.ink,
    ),
    decoration: InputDecoration(
      hintText: widget.hint,
      prefixIcon: const Padding(
        padding: EdgeInsets.only(left: 14, right: 8),
        child: Text(
          'Rp',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.sub,
          ),
        ),
      ),
      prefixIconConstraints: const BoxConstraints(),
    ),
  );
}

/// Pilihan dropdown. `options` = nilai → label.
class AppSelect<T> extends StatelessWidget {
  const AppSelect({
    required this.value,
    required this.options,
    required this.onChanged,
    this.hint,
    super.key,
  });
  final T? value;
  final Map<T, String> options;
  final ValueChanged<T>? onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    key: ValueKey((value, options.length)),
    initialValue: options.containsKey(value) ? value : null,
    isExpanded: true,
    hint: hint == null
        ? null
        : Text(hint!, style: const TextStyle(color: AppColors.muted)),
    dropdownColor: Colors.white,
    borderRadius: BorderRadius.circular(14),
    icon: const Icon(Icons.expand_more_rounded, color: AppColors.sub),
    style: const TextStyle(
      fontFamily: 'PlusJakartaSans',
      fontSize: 14.5,
      fontWeight: FontWeight.w500,
      color: AppColors.ink,
    ),
    items: [
      for (final e in options.entries)
        DropdownMenuItem(
          value: e.key,
          child: Text(e.value, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: onChanged == null
        ? null
        : (v) {
            if (v is T) onChanged!(v);
          },
  );
}

/// Pilihan berderet (segmented) di atas latar abu. Untuk ≤ 4 pilihan pendek.
class Segmented<T> extends StatelessWidget {
  const Segmented({
    required this.value,
    required this.options,
    required this.onChanged,
    this.icons,
    super.key,
  });
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final Map<T, IconData>? icons;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      children: [
        for (final e in options.entries)
          Expanded(
            child: Semantics(
              button: true,
              selected: e.key == value,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onChanged(e.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: e.key == value ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: e.key == value
                        ? [
                            BoxShadow(
                              color: AppColors.ink.withValues(alpha: .08),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Column(
                    children: [
                      if (icons?[e.key] != null) ...[
                        Icon(
                          icons![e.key],
                          size: 19,
                          color: e.key == value
                              ? AppColors.primaryDark
                              : AppColors.sub,
                        ),
                        const SizedBox(height: 3),
                      ],
                      Text(
                        e.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: icons == null ? 13 : 12,
                          fontWeight: FontWeight.w700,
                          color: e.key == value
                              ? AppColors.primaryDark
                              : AppColors.sub,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Chip pilihan; bungkus dengan `Wrap` atau [ChipRow] untuk filter geser.
class ChoiceTag extends StatelessWidget {
  const ChoiceTag(
    this.label, {
    required this.selected,
    required this.onTap,
    this.icon,
    super.key,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? AppColors.peach : Colors.white,
    shape: StadiumBorder(
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.lineStrong,
      ),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8.5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.primaryDark : AppColors.sub,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.primaryDark : AppColors.ink,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Deretan chip yang bisa digeser ke samping.
class ChipRow extends StatelessWidget {
  const ChipRow({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => isTablet(context)
      // Tablet: cukup ruang, jadi pindah baris alih-alih menggeser keluar
      // kolomnya.
      ? Wrap(spacing: 8, runSpacing: 8, children: children)
      : SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(spacing: 8, children: children),
        );
}

/// Baris sakelar: judul, keterangan, switch di kanan.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    super.key,
  });
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onChanged == null ? null : () => onChanged!(!value),
    borderRadius: BorderRadius.circular(12),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: AppColors.sub,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    ),
  );
}

/// Tombol − angka +.
class QtyStepper extends StatelessWidget {
  const QtyStepper({
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 999,
    super.key,
  });
  final int value;
  final ValueChanged<int> onChanged;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, int next, String label) => IconButton(
      onPressed: next < min || next > max ? null : () => onChanged(next),
      icon: Icon(icon, size: 18),
      tooltip: label,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceAlt,
        foregroundColor: AppColors.ink,
        minimumSize: const Size.square(36),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        btn(Icons.remove_rounded, value - 1, 'Kurangi'),
        SizedBox(
          width: 34,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ),
        btn(Icons.add_rounded, value + 1, 'Tambah'),
      ],
    );
  }
}
