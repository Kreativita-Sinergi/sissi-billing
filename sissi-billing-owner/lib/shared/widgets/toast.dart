import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

class _Item {
  _Item(this.id, this.title, this.message, this.icon, this.tone);
  final String id;
  final String title;
  final String? message;
  final IconData icon;
  final Tone tone;
}

/// Pemberitahuan singkat di atas layar; bisa dipanggil dari mana saja.
/// [ToastHost] dipasang sekali di akar aplikasi.
abstract final class Toast {
  static final _items = ValueNotifier<List<_Item>>(const []);
  static int _seq = 0;

  static void _show(
    String title,
    String? message,
    IconData icon,
    Tone tone, {
    String? id,
    int ms = 3500,
  }) {
    final item = _Item(id ?? 't${_seq++}', title, message, icon, tone);
    // Toast dengan id sama tidak ditumpuk; paling banyak tiga terlihat.
    final rest = _items.value.where((t) => t.id != item.id).toList();
    _items.value = [...rest.skip(rest.length > 2 ? rest.length - 2 : 0), item];
    Timer(Duration(milliseconds: ms), () => _remove(item));
  }

  static void _remove(_Item item) =>
      _items.value = _items.value.where((t) => t != item).toList();

  static void success(String title, [String? message]) =>
      _show(title, message, Icons.check_circle_outline_rounded, Tone.success);
  static void error(String title, [String? message, String? id]) => _show(
    title,
    message,
    Icons.error_outline_rounded,
    Tone.danger,
    id: id,
    ms: 6000,
  );
  static void warning(String title, [String? message]) => _show(
    title,
    message,
    Icons.warning_amber_rounded,
    Tone.warning,
    ms: 5000,
  );
  static void info(String title, [String? message]) =>
      _show(title, message, Icons.info_outline_rounded, Tone.info);
  static void call(String title, [String? message]) => _show(
    title,
    message,
    Icons.notifications_active_outlined,
    Tone.primary,
    ms: 8000,
  );
}

class ToastHost extends StatelessWidget {
  const ToastHost({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      Positioned(
        left: 12,
        right: 12,
        top: MediaQuery.paddingOf(context).top + 8,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ValueListenableBuilder(
              valueListenable: Toast._items,
              builder: (context, items, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final t in items) _ToastCard(t, key: ObjectKey(t)),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _ToastCard extends StatelessWidget {
  const _ToastCard(this.item, {super.key});
  final _Item item;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(begin: 0, end: 1),
    duration: const Duration(milliseconds: 220),
    curve: Curves.easeOut,
    builder: (_, v, child) => Opacity(
      opacity: v,
      child: Transform.translate(
        offset: Offset(0, -12 * (1 - v)),
        child: child,
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.white,
        elevation: 10,
        shadowColor: AppColors.ink.withValues(alpha: .35),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Toast._remove(item),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                IconTile(item.icon, tone: item.tone, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (item.message != null)
                        Text(
                          item.message!,
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.3,
                            color: AppColors.sub,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
