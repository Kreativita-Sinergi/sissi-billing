import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/features/catalog/catalog_utils.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

/// Label konsol (PS5, PS4 …) — gelap untuk konsol tertentu, terang untuk
/// "SEMUA".
class ConsoleChip extends StatelessWidget {
  const ConsoleChip(this.type, {this.light = false, super.key});
  final String type;
  final bool light;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: light ? AppColors.primaryLight : AppColors.charcoal,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      type,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 11,
        height: 1.3,
        fontWeight: FontWeight.w800,
        color: light ? AppColors.primaryDark : Colors.white,
      ),
    ),
  );
}

/// Pilihan tunggal berbentuk chip yang membungkus ke baris berikutnya.
class ChoiceWrap extends StatelessWidget {
  const ChoiceWrap({
    required this.value,
    required this.options,
    required this.onChanged,
    super.key,
  });
  final String value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final e in options.entries)
        ChoiceTag(
          e.value,
          selected: e.key == value,
          onTap: () => onChanged(e.key),
        ),
    ],
  );
}

/// Beberapa isian sejajar, rata atas.
class FieldRow extends StatelessWidget {
  const FieldRow({required this.children, this.flex, super.key});
  final List<Widget> children;
  final List<int>? flex;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 12,
    children: [
      for (final (i, c) in children.indexed)
        Expanded(flex: flex?[i] ?? 1, child: c),
    ],
  );
}

/// Alur simpan/hapus yang sama untuk semua form katalog: tombol terkunci saat
/// mengirim, toast, data terkait dimuat ulang, lalu lembar ditutup.
mixin CatalogForm<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool saving = false;
  String? error;

  /// Batalkan provider yang isinya berubah.
  void refreshData(ProviderContainer c);

  void fail(String message) => setState(() => error = message);

  Future<void> submit(
    Future<Object?> Function(Api api) call, {
    required String done,
    String? detail,
    String failed = 'Gagal menyimpan',
  }) async {
    // Tetap berlaku walau lembarnya digeser tutup sebelum server menjawab.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await call(container.read(apiProvider));
      refreshData(container);
      Toast.success(done, detail);
      if (mounted) Navigator.pop(context);
    } on ApiException catch (e) {
      Toast.error(failed, e.message);
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> remove(
    String path, {
    required String title,
    required String message,
    required String done,
  }) async {
    final ok = await confirm(
      context,
      title: title,
      message: message,
      confirmLabel: 'Hapus',
      danger: true,
    );
    if (!ok || !mounted) return;
    await submit(
      (api) => api.delete(path),
      done: done,
      failed: 'Gagal menghapus',
    );
  }

  /// Hapus (data lama) atau Batal (data baru) di kiri, Simpan di kanan.
  List<Widget> formActions({
    required VoidCallback onSave,
    VoidCallback? onRemove,
    String removeLabel = 'Hapus',
    bool editing = true,
  }) => [
    if (editing)
      AppButton(
        removeLabel,
        icon: onRemove == null ? null : Icons.delete_outline_rounded,
        kind: ButtonKind.dangerSoft,
        onPressed: saving ? null : onRemove,
      )
    else
      AppButton(
        'Batal',
        kind: ButtonKind.outline,
        onPressed: saving ? null : () => Navigator.pop(context),
      ),
    AppButton('Simpan', loading: saving, onPressed: onSave),
  ];

  /// Isi form: jarak seragam + pesan galat di bawah.
  Widget formBody(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      ...children,
      if (error != null)
        Text(
          error!,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.danger,
          ),
        ),
    ],
  );
}

/// Tujuh tombol hari (1 = Senin … 7 = Minggu).
class DayPicker extends StatelessWidget {
  const DayPicker(
    this.days, {
    required this.onToggle,
    this.tone = Tone.primary,
    super.key,
  });
  final Set<int> days;
  final ValueChanged<int> onToggle;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 5,
    children: [
      for (final (i, d) in dayNames.indexed)
        Expanded(
          child: _Day(
            d,
            selected: days.contains(i + 1),
            tone: tone,
            onTap: () => onToggle(i + 1),
          ),
        ),
    ],
  );
}

class _Day extends StatelessWidget {
  const _Day(
    this.label, {
    required this.selected,
    required this.tone,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final Tone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? tone.bg : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: selected ? tone.fg : AppColors.lineStrong,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 42,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? tone.fg : AppColors.sub,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Jam 24 jam yang dipilih lewat pemilih waktu Android.
class TimeButton extends StatelessWidget {
  const TimeButton(
    this.value,
    this.onChanged, {
    required this.label,
    super.key,
  });
  final int value;
  final ValueChanged<int> onChanged;
  final String label;

  Future<void> pick(BuildContext context) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: value ~/ 60 % 24, minute: value % 60),
      helpText: label,
      builder: (c, child) => MediaQuery(
        data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t != null && context.mounted) onChanged(t.hour * 60 + t.minute);
  }

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => pick(context),
    borderRadius: BorderRadius.circular(12),
    child: InputDecorator(
      decoration: const InputDecoration(
        suffixIcon: Icon(Icons.schedule_rounded, size: 20),
      ),
      child: Text(
        hhmm(value),
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),
    ),
  );
}
