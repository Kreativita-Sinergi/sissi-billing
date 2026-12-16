import 'package:flutter/material.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Buka form sebagai lembar bawah (HP) atau dialog di tengah (tablet).
/// [builder] mengembalikan [AppSheet].
Future<T?> showSheet<T>(
  BuildContext context,
  WidgetBuilder builder, {
  bool dismissible = true,
  double maxWidth = 620,
}) {
  if (isTablet(context)) {
    return showDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      builder: (c) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: MediaQuery.removePadding(
            context: c,
            removeBottom: true,
            child: PopScope(
              canPop: dismissible,
              child: Builder(builder: builder),
            ),
          ),
        ),
      ),
    );
  }
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    useSafeArea: true,
    backgroundColor: Colors.white,
    constraints: const BoxConstraints(maxWidth: 620),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (c) => PopScope(canPop: dismissible, child: builder(c)),
  );
}

/// Isi lembar: ikon + judul + subjudul, isi yang bisa digulir, dan baris aksi
/// yang tetap terlihat di bawah (di atas keyboard).
class AppSheet extends StatelessWidget {
  const AppSheet({
    required this.title,
    this.subtitle,
    this.icon,
    this.tone = Tone.primary,
    this.child,
    this.actions = const [],
    this.closable = true,
    super.key,
  });
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Tone tone;
  final Widget? child;

  /// Tombol bawah, dibagi sama lebar.
  final List<Widget> actions;
  final bool closable;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 12, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                IconTile(icon!, tone: tone, size: 44),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.h2),
                    if (subtitle != null) ...[
                      const SizedBox(height: 3),
                      Text(subtitle!, style: AppText.sub),
                    ],
                  ],
                ),
              ),
              if (closable)
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: AppColors.sub),
                  tooltip: 'Tutup',
                )
              else
                const SizedBox(width: 8),
            ],
          ),
        ),
        if (child != null)
          Flexible(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: child,
            ),
          ),
        SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, actions.isEmpty ? 8 : 16),
            child: Row(
              spacing: 12,
              children: [for (final a in actions) Expanded(child: a)],
            ),
          ),
        ),
      ],
    ),
  );
}

/// Konfirmasi ya/tidak.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = 'Ya, lanjutkan',
  bool danger = false,
}) async =>
    await showSheet<bool>(
      context,
      (c) => AppSheet(
        title: title,
        icon: danger ? Icons.warning_amber_rounded : Icons.help_outline_rounded,
        tone: danger ? Tone.danger : Tone.primary,
        actions: [
          AppButton(
            'Batal',
            kind: ButtonKind.outline,
            onPressed: () => Navigator.pop(c, false),
          ),
          AppButton(
            confirmLabel,
            kind: danger ? ButtonKind.danger : ButtonKind.primary,
            onPressed: () => Navigator.pop(c, true),
          ),
        ],
        child: message == null
            ? null
            : Text(message, style: AppText.body.copyWith(color: AppColors.sub)),
      ),
      maxWidth: 460,
    ) ??
    false;
