import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Isi halaman: daftar yang bisa digulir + tarik untuk memuat ulang. Judul
/// halaman & menu bawah sudah disediakan AppShell — halaman tidak memakai
/// Scaffold sendiri.
class PageBody extends StatelessWidget {
  const PageBody({
    required this.children,
    this.onRefresh,
    this.spacing = 14,
    super.key,
  });
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final list = LayoutBuilder(
      builder: (_, c) => ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: pagePadding(c.maxWidth),
        itemCount: children.length,
        separatorBuilder: (_, _) => SizedBox(height: spacing),
        itemBuilder: (_, i) => children[i],
      ),
    );
    return onRefresh == null
        ? list
        : RefreshIndicator(onRefresh: onRefresh!, child: list);
  }
}

/// Jarak tepi isi halaman; di layar sangat lebar isinya berhenti di 1280.
EdgeInsets pagePadding(double width) {
  final side = width > 1328
      ? (width - 1280) / 2
      : width >= 640
      ? 24.0
      : 16.0;
  return EdgeInsets.fromLTRB(side, 16, side, 28);
}

/// Tablet (posisi apa pun): menu di samping dan form berupa dialog.
bool isTablet(BuildContext context) =>
    MediaQuery.sizeOf(context).shortestSide >= 600;

/// Bersebelahan (dibagi menurut [flex]) bila cukup lebar, bertumpuk di HP.
/// Susunan widget-nya tetap, jadi isian form tidak hilang saat layar diputar.
class SplitRow extends StatelessWidget {
  const SplitRow({
    required this.children,
    this.flex = const [],
    this.minWidth = 600,
    this.gap = 14,
    this.stretch = false,
    this.reverse = false,
    super.key,
  });
  final List<Widget> children;

  /// Kosong = sama lebar.
  final List<int> flex;
  final double minWidth;
  final double gap;

  /// Samakan tinggi saat bersebelahan (isi tidak boleh memakai LayoutBuilder).
  final bool stretch;

  /// Saat bersebelahan, yang pertama ada di kanan.
  final bool reverse;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final wide = c.maxWidth >= minWidth;
      final row = Flex(
        direction: wide ? Axis.horizontal : Axis.vertical,
        mainAxisSize: wide ? MainAxisSize.max : MainAxisSize.min,
        crossAxisAlignment: !wide || stretch
            ? CrossAxisAlignment.stretch
            : CrossAxisAlignment.start,
        textDirection: wide && reverse ? TextDirection.rtl : TextDirection.ltr,
        spacing: gap,
        children: [
          for (final (i, child) in children.indexed)
            Flexible(
              flex: flex.isEmpty ? 1 : flex[i],
              fit: wide ? FlexFit.tight : FlexFit.loose,
              child: child,
            ),
        ],
      );
      return wide && stretch ? IntrinsicHeight(child: row) : row;
    },
  );
}

/// Kartu dengan tinggi berbeda-beda: tiap kartu masuk ke kolom yang paling
/// pendek saat itu, supaya ujung bawah kolom kurang lebih rata.
class CardColumns extends StatelessWidget {
  const CardColumns({
    required this.children,
    this.minWidth = 320,
    this.gap = 14,
    this.maxColumns = 3,
    super.key,
  });
  final List<Widget> children;
  final double minWidth;
  final double gap;
  final int maxColumns;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => _Masonry(
      columns: ((c.maxWidth + gap) / (minWidth + gap)).floor().clamp(
        1,
        maxColumns,
      ),
      gap: gap,
      children: children,
    ),
  );
}

class _Masonry extends MultiChildRenderObjectWidget {
  const _Masonry({
    required this.columns,
    required this.gap,
    required super.children,
  });
  final int columns;
  final double gap;

  @override
  _RenderMasonry createRenderObject(BuildContext context) =>
      _RenderMasonry(columns, gap);

  @override
  void updateRenderObject(BuildContext context, _RenderMasonry r) => r
    ..columns = columns
    ..gap = gap;
}

class _MasonryData extends ContainerBoxParentData<RenderBox> {}

class _RenderMasonry extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _MasonryData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _MasonryData> {
  _RenderMasonry(this._columns, this._gap);

  int _columns;
  int get columns => _columns;
  set columns(int v) {
    if (v == _columns) return;
    _columns = v;
    markNeedsLayout();
  }

  double _gap;
  double get gap => _gap;
  set gap(double v) {
    if (v == _gap) return;
    _gap = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _MasonryData) child.parentData = _MasonryData();
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final w = (width - _gap * (_columns - 1)) / _columns;
    final heights = List<double>.filled(_columns, 0);
    var child = firstChild;
    while (child != null) {
      child.layout(BoxConstraints.tightFor(width: w), parentUsesSize: true);
      var col = 0;
      for (var i = 1; i < _columns; i++) {
        if (heights[i] < heights[col] - .5) col = i;
      }
      final top = heights[col] == 0 ? 0.0 : heights[col] + _gap;
      final data = child.parentData! as _MasonryData
        ..offset = Offset(col * (w + _gap), top);
      heights[col] = top + child.size.height;
      child = data.nextSibling;
    }
    size = constraints.constrain(
      Size(width, heights.reduce((a, b) => a > b ? a : b)),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Grid yang jumlah kolomnya mengikuti lebar; tinggi tiap item bebas.
class ResponsiveGrid extends StatelessWidget {
  const ResponsiveGrid({
    required this.children,
    this.minWidth = 300,
    this.gap = 12,
    this.maxColumns = 6,
    this.equalHeight = false,
    super.key,
  });
  final List<Widget> children;
  final double minWidth;
  final double gap;
  final int maxColumns;

  /// Samakan tinggi tiap baris (isi tidak boleh memakai LayoutBuilder).
  final bool equalHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final cols = ((c.maxWidth + gap) / (minWidth + gap)).floor().clamp(
        1,
        maxColumns,
      );
      if (equalHeight && cols > 1) {
        return Column(
          spacing: gap,
          children: [
            for (var i = 0; i < children.length; i += cols)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    for (var j = i; j < i + cols; j++)
                      Expanded(
                        child: j < children.length
                            ? children[j]
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
          ],
        );
      }
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final child in children) SizedBox(width: w - .01, child: child),
        ],
      );
    },
  );
}

/// Kartu putih. `onTap` membuatnya bisa ditekan.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color = Colors.white,
    this.borderColor = AppColors.line,
    super.key,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      boxShadow: [
        BoxShadow(
          color: AppColors.ink.withValues(alpha: .05),
          blurRadius: 16,
          spreadRadius: -6,
          offset: const Offset(0, 6),
        ),
      ],
    ),
    child: Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

/// Kartu bagian dengan judul, subjudul, ikon, dan aksi di kanan.
class SectionCard extends StatelessWidget {
  const SectionCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.icon,
    this.action,
    super.key,
  });
  final String title;
  final String? subtitle;
  final IconData? icon;
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[IconTile(icon!), const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppText.title),
                  if (subtitle != null) Text(subtitle!, style: AppText.sub),
                ],
              ),
            ),
            if (action != null) ...[const SizedBox(width: 8), action!],
          ],
        ),
        const SizedBox(height: 14),
        child,
      ],
    ),
  );
}

/// Label kiri — nilai kanan.
class InfoRow extends StatelessWidget {
  const InfoRow(
    this.label,
    this.value, {
    this.bold = false,
    this.color,
    this.valueSize,
    super.key,
  });
  final String label;
  final String value;
  final bool bold;

  /// Warna nilai (dan label bila [bold]).
  final Color? color;
  final double? valueSize;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          // Lebar dibagi menurut panjang teks, supaya hanya yang memang
          // tidak muat yang turun baris.
          flex: label.length + 4,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: bold ? (color ?? AppColors.ink) : AppColors.sub,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          flex: value.length + 5,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: valueSize ?? (bold ? 15 : 13.5),
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: color ?? AppColors.ink,
              fontFeatures: AppText.tabular,
            ),
          ),
        ),
      ],
    ),
  );
}

class LoadingState extends StatelessWidget {
  const LoadingState({this.label = 'Memuat…', super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 64),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(strokeWidth: 3),
          const SizedBox(height: 14),
          Text(label, style: AppText.sub),
        ],
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.action,
    super.key,
  });
  final String title;
  final String? message;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconTile(icon, size: 56),
          const SizedBox(height: 12),
          Text(title, style: AppText.title, textAlign: TextAlign.center),
          if (message != null) ...[
            const SizedBox(height: 4),
            Text(message!, style: AppText.sub, textAlign: TextAlign.center),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}

class ErrorState extends StatelessWidget {
  const ErrorState({required this.message, this.onRetry, super.key});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.danger,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            AppButton(
              'Coba lagi',
              onPressed: onRetry,
              icon: Icons.refresh_rounded,
              kind: ButtonKind.outline,
              small: true,
            ),
          ],
        ],
      ),
    ),
  );
}

/// Tampilkan AsyncValue: isi lama tetap tampil saat memuat ulang; galat hanya
/// menggantikan isi bila belum pernah ada data.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    required this.value,
    required this.builder,
    this.onRetry,
    this.loading,
    super.key,
  });
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback? onRetry;
  final Widget? loading;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return builder(value.requireValue);
    if (value.hasError)
      return ErrorState(message: errorMessage(value.error), onRetry: onRetry);
    return loading ?? const LoadingState();
  }
}

/// Ubin angka ringkas (KPI).
class StatCard extends StatelessWidget {
  const StatCard({
    required this.label,
    required this.value,
    this.icon,
    this.tone = Tone.primary,
    this.hint,
    this.hintColor,
    this.progress,
    this.onTap,
    super.key,
  });
  final String label;
  final String value;
  final IconData? icon;
  final Tone tone;
  final String? hint;
  final Color? hintColor;

  /// 0..1 — bilah tipis di bawah angka.
  final double? progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: onTap,
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              IconTile(icon!, tone: tone, size: 36),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.25,
                  fontWeight: FontWeight.w600,
                  color: AppColors.sub,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: AppText.moneyBig.copyWith(fontSize: 20)),
        ),
        if (progress != null) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress!.clamp(0, 1),
              minHeight: 6,
              backgroundColor: AppColors.surfaceAlt,
            ),
          ),
        ],
        if (hint != null) ...[
          const SizedBox(height: 5),
          Text(
            hint!,
            style: TextStyle(
              fontSize: 12,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: hintColor ?? AppColors.sub,
            ),
          ),
        ],
      ],
    ),
  );
}
