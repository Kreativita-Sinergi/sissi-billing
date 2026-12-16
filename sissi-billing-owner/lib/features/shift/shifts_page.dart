import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/print/printer.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/core/utils/session_clock.dart';
import 'package:sissi_billing_owner/features/members/kpi_highlight.dart';
import 'package:sissi_billing_owner/features/reports/report_range.dart';
import 'package:sissi_billing_owner/features/shift/shift_sheets.dart';
import 'package:sissi_billing_owner/features/shift/shift_utils.dart';
import 'package:sissi_billing_owner/features/transactions/csv.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/live.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

class ShiftsPage extends ConsumerStatefulWidget {
  const ShiftsPage({super.key});

  @override
  ConsumerState<ShiftsPage> createState() => _ShiftsPageState();
}

class _ShiftsPageState extends ConsumerState<ShiftsPage> {
  DayRange _range = shiftPresets(DateTime.now())['7 hari']!;

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(shiftHistoryProvider(_range));
    return PageBody(
      onRefresh: () async {
        ref.invalidate(shiftHistoryProvider);
        await ref
            .refresh(currentShiftProvider.future)
            .then((_) {}, onError: (_) {});
      },
      children: [
        AsyncView(
          value: ref.watch(currentShiftProvider),
          onRetry: () => ref.invalidate(currentShiftProvider),
          builder: (s) => s == null ? const _NoShift() : _CurrentShift(s),
        ),
        const SizedBox(),
        const Text('Riwayat shift', style: AppText.h2),
        _filters(),
        AsyncView(
          value: history,
          onRetry: () => ref.invalidate(shiftHistoryProvider(_range)),
          builder: (all) =>
              _History(all.where((s) => s.isClosed).toList(), _range),
        ),
      ],
    );
  }

  Widget _filters() {
    final presets = shiftPresets(DateTime.now());
    final custom = !presets.containsValue(_range);
    return ChipRow(
      children: [
        for (final p in presets.entries)
          ChoiceTag(
            p.key,
            selected: p.value == _range,
            onTap: () => setState(() => _range = p.value),
          ),
        ChoiceTag(
          custom
              ? '${Fmt.date(_range.from)} – ${Fmt.date(_range.to)}'
              : 'Pilih tanggal',
          icon: Icons.calendar_month_outlined,
          selected: custom,
          onTap: () async {
            final r = await pickRange(context, _range);
            if (r != null && mounted) setState(() => _range = r);
          },
        ),
      ],
    );
  }
}

class _NoShift extends StatelessWidget {
  const _NoShift();

  @override
  Widget build(BuildContext context) => AppCard(
    color: AppColors.peach,
    borderColor: AppColors.primarySoft,
    child: Column(
      spacing: 14,
      children: [
        const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.primary),
            Expanded(
              child: Text(
                'Belum ada shift yang dibuka. Transaksi tetap bisa jalan, tapi tidak masuk hitungan laci kas mana pun.',
                style: AppText.bold,
              ),
            ),
          ],
        ),
        AppButton(
          'Buka shift',
          icon: Icons.account_balance_wallet_outlined,
          expand: true,
          onPressed: () => showOpenShift(context),
        ),
      ],
    ),
  );
}

const _methodColor = {
  'cash': AppColors.success,
  'qris': AppColors.info,
  'transfer': AppColors.purple,
  'debit': AppColors.teal,
  'balance': AppColors.primary,
};

class _CurrentShift extends ConsumerWidget {
  const _CurrentShift(this.s);
  final Shift s;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    final total = s.totalSales;
    final methods = s.byMethod.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topup = s.topupCash + s.topupNonCash;
    // Tablet: angka & tombol di kiri, rincian di kanan.
    return SplitRow(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            KpiHighlight(
              label: 'Shift berjalan · ${s.userName}',
              value: Fmt.rupiah(total),
              icon: Icons.account_balance_wallet_outlined,
              hint:
                  'Sejak ${Fmt.time(s.openedAt)} · ${s.transactions} transaksi',
            ),
            EqualRow(
              children: [
                StatCard(
                  label: 'Penjualan tunai',
                  value: Fmt.rupiah(s.cashSales),
                  icon: Icons.payments_outlined,
                  tone: Tone.success,
                  progress: total == 0 ? 0 : s.cashSales / total,
                ),
                StatCard(
                  label: 'Non-tunai',
                  value: Fmt.rupiah(s.nonCashSales),
                  icon: Icons.qr_code_rounded,
                  tone: Tone.info,
                  progress: total == 0 ? 0 : s.nonCashSales / total,
                ),
              ],
            ),
            StatCard(
              label: 'Kas seharusnya di laci',
              value: Fmt.rupiah(s.expectedCash),
              icon: Icons.savings_outlined,
              tone: Tone.purple,
              hint: 'Modal ${Fmt.rupiah(s.openingCash)} + tunai',
            ),
            AppButton(
              'Tutup shift',
              icon: Icons.lock_outline_rounded,
              kind: ButtonKind.dark,
              onPressed: () => showCloseShift(context, s),
            ),
          ],
        ),
        Live(
          every: const Duration(seconds: 30),
          builder: (context, now) => SectionCard(
            title: 'Rincian shift berjalan',
            subtitle: [
              'Dibuka ${Fmt.dateTime(s.openedAt)}',
              'sudah ${Fmt.duration(s.seconds(now))}',
              if (s.note.isNotEmpty) s.note,
            ].join(' · '),
            icon: Icons.timer_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                ShiftSummary(s),
                const Text('Penjualan per metode bayar', style: AppText.bold),
                if (methods.isEmpty)
                  const Text(
                    'Belum ada transaksi di shift ini.',
                    style: AppText.sub,
                  ),
                for (final m in methods)
                  _MethodBar(m.key, m.value, total == 0 ? 0 : m.value / total),
                if (topup > 0)
                  Text(
                    'Isi ulang saldo member: ${Fmt.rupiah(topup)} (tunai ${Fmt.rupiah(s.topupCash)}). Bukan penjualan, tapi tunainya masuk laci.',
                    style: AppText.sub,
                  ),
                AppButton(
                  'Cetak sementara',
                  icon: Icons.print_outlined,
                  kind: ButtonKind.outline,
                  small: true,
                  onPressed: () => ref
                      .read(printerProvider.notifier)
                      .printShift(s, settings),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MethodBar extends StatelessWidget {
  const _MethodBar(this.method, this.value, this.share);
  final String method;
  final int value;
  final double share;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      InfoRow(
        Fmt.paymentMethod(method),
        '${Fmt.rupiah(value)} · ${(share * 100).round()}%',
      ),
      const SizedBox(height: 3),
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(
          value: share.clamp(0, 1),
          minHeight: 7,
          color: _methodColor[method] ?? AppColors.charcoal,
          backgroundColor: AppColors.surfaceAlt,
        ),
      ),
    ],
  );
}

class _History extends StatelessWidget {
  const _History(this.shifts, this.range);
  final List<Shift> shifts;
  final DayRange range;

  @override
  Widget build(BuildContext context) {
    if (shifts.isEmpty) {
      return const AppCard(
        child: EmptyState(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Belum ada shift yang ditutup',
          message:
              'Shift yang sudah ditutup pada rentang tanggal ini akan tampil di sini, lengkap dengan selisih kasnya.',
        ),
      );
    }
    final diff = shifts.fold(0, (a, s) => a + (s.difference ?? 0));
    final mismatched = shifts.where((s) => (s.difference ?? 0) != 0).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InfoRow('Shift ditutup', '${shifts.length}'),
              InfoRow(
                'Total penjualan',
                Fmt.rupiah(shifts.fold(0, (a, s) => a + s.totalSales)),
              ),
              InfoRow(
                'Selisih kas${mismatched > 0 ? ' ($mismatched shift tidak pas)' : ''}',
                signedRupiah(diff),
                color: diffTone(diff).fg,
              ),
              const SizedBox(height: 8),
              AppButton(
                'Ekspor CSV',
                icon: Icons.download_rounded,
                kind: ButtonKind.outline,
                small: true,
                onPressed: () => shareCsv(
                  'shift-${Fmt.isoDate(range.from)}_${Fmt.isoDate(range.to)}.csv',
                  shiftsCsv(shifts),
                ),
              ),
            ],
          ),
        ),
        ResponsiveGrid(
          gap: 10,
          equalHeight: true,
          children: [
            for (final s in shifts) _ShiftCard(s, key: ValueKey(s.id)),
          ],
        ),
      ],
    );
  }
}

class _ShiftCard extends StatelessWidget {
  const _ShiftCard(this.s, {super.key});
  final Shift s;

  @override
  Widget build(BuildContext context) => AppCard(
    onTap: () => showShiftDetail(context, s),
    padding: const EdgeInsets.all(14),
    child: Row(
      spacing: 12,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.userName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title,
              ),
              Text(
                '${Fmt.dateTime(s.openedAt)} – ${s.closedAt == null ? '…' : Fmt.time(s.closedAt!)}',
                style: AppText.caption.copyWith(color: AppColors.sub),
              ),
              Text(
                '${Fmt.duration(s.seconds(serverNow()))} · ${s.transactions} transaksi',
                style: AppText.caption.copyWith(color: AppColors.sub),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: 5,
          children: [
            Text(Fmt.rupiah(s.totalSales), style: AppText.money),
            DiffPill(s.difference ?? 0),
          ],
        ),
      ],
    ),
  );
}
