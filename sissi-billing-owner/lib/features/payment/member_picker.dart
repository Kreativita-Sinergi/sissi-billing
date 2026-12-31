import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';

bool memberMatches(Member m, String query) {
  final q = query.trim().toLowerCase();
  return q.isEmpty ||
      m.name.toLowerCase().contains(q) ||
      m.code.toLowerCase().contains(q) ||
      m.phone.contains(q);
}

/// Pilih member (cari nama / kode / no. HP). Dipakai saat mulai sesi, booking,
/// dan bayar pakai saldo. [value] = id member atau null.
class MemberPicker extends ConsumerStatefulWidget {
  const MemberPicker({
    required this.value,
    required this.onChanged,
    this.minBalance,
    super.key,
  });
  final String? value;
  final ValueChanged<Member?> onChanged;

  /// Tandai merah bila saldo member kurang dari ini.
  final int? minBalance;

  @override
  ConsumerState<MemberPicker> createState() => _MemberPickerState();
}

class _MemberPickerState extends ConsumerState<MemberPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final members = ref.watch(membersProvider).value ?? const <Member>[];
    final selected = members.where((m) => m.id == widget.value).firstOrNull;
    if (selected != null) {
      final short =
          widget.minBalance != null && selected.balance < widget.minBalance!;
      return Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
        decoration: BoxDecoration(
          color: AppColors.peach,
          border: Border.all(color: AppColors.primarySoft),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white,
              child: Icon(
                Icons.person_outline_rounded,
                size: 20,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${selected.name} · ${selected.code}',
                    style: AppText.bold,
                  ),
                  Text(
                    'Saldo ${Fmt.rupiah(selected.balance)}${short ? ', tidak cukup' : ''}'
                    '${selected.timeMinutes > 0 ? ' · Waktu ${Fmt.minutes(selected.timeMinutes)}' : ''}',
                    style: AppText.sub.copyWith(
                      color: short ? AppColors.danger : AppColors.sub,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => widget.onChanged(null),
              icon: const Icon(Icons.close_rounded, size: 18),
              tooltip: 'Ganti member',
            ),
          ],
        ),
      );
    }
    final results = members
        .where((m) => m.isActive && memberMatches(m, _q))
        .take(_q.isEmpty ? 4 : 8)
        .toList();
    return Column(
      children: [
        AppInput(
          icon: Icons.search_rounded,
          hint: 'Cari nama, kode, atau no. HP',
          onChanged: (v) => setState(() => _q = v),
        ),
        const SizedBox(height: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(12),
          ),
          child: results.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      members.isEmpty
                          ? 'Belum ada member.'
                          : 'Member tidak ditemukan.',
                      style: AppText.sub,
                    ),
                  ),
                )
              : Column(
                  children: [
                    for (final (i, m) in results.indexed) ...[
                      if (i > 0) const Divider(),
                      InkWell(
                        onTap: () => widget.onChanged(m),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(m.name, style: AppText.bold),
                                    Text(
                                      [
                                        m.code,
                                        if (m.phone.isNotEmpty) m.phone,
                                        if (m.timeMinutes > 0)
                                          'Waktu ${Fmt.minutes(m.timeMinutes)}',
                                      ].join(' · '),
                                      style: AppText.caption.copyWith(
                                        color: AppColors.sub,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                Fmt.rupiah(m.balance),
                                style: AppText.money.copyWith(
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
