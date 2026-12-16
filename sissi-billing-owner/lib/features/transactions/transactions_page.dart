import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/theme/app_colors.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/transactions/csv.dart';
import 'package:sissi_billing_owner/features/transactions/transaction_detail_sheet.dart';
import 'package:sissi_billing_owner/features/transactions/transactions.dart';
import 'package:sissi_billing_owner/shared/widgets/button.dart';
import 'package:sissi_billing_owner/shared/widgets/fields.dart';
import 'package:sissi_billing_owner/shared/widgets/layout.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

class TransactionsPage extends ConsumerStatefulWidget {
  const TransactionsPage({super.key});

  @override
  ConsumerState<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends ConsumerState<TransactionsPage> {
  TxFilter _filter = TxFilter.today();
  Timer? _debounce;
  bool _exporting = false;

  /// Hasil filter sebelumnya tetap tampil sambil yang baru dimuat.
  TxPage? _last;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _filter = _filter.copyWith(search: v.trim()));
    });
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: DateTime.parse(_filter.from),
        end: DateTime.parse(_filter.to),
      ),
      helpText: 'Rentang tanggal',
      saveText: 'Terapkan',
    );
    if (r == null || !mounted) return;
    setState(
      () => _filter = _filter.copyWith(
        from: Fmt.isoDate(r.start),
        to: Fmt.isoDate(r.end),
      ),
    );
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    try {
      final items = await fetchAllTx(ref.read(apiProvider), _filter);
      if (items.isEmpty) {
        Toast.info(
          'Tidak ada transaksi',
          'Tidak ada data untuk diekspor pada filter ini.',
        );
      } else {
        await shareCsv(
          'transaksi_${_filter.from}_${_filter.to}.csv',
          txCsvRows(items),
        );
      }
    } on ApiException catch (e) {
      Toast.error('Gagal ekspor', e.message);
    } on PlatformException {
      Toast.error('Gagal ekspor', 'Berkas tidak bisa dibagikan.');
    } on FileSystemException {
      Toast.error(
        'Gagal ekspor',
        'Berkas tidak bisa disimpan di HP / tablet ini.',
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = txPageProvider(_filter);
    final value = ref.watch(provider);
    if (value.hasValue) _last = value.requireValue;
    final data = value.hasError && !value.hasValue ? null : _last;
    final presets = txDatePresets();
    final matched = presets.entries
        .where((e) => e.value == (_filter.from, _filter.to))
        .firstOrNull
        ?.key;
    final from = DateTime.parse(_filter.from);
    final to = DateTime.parse(_filter.to);

    return PageBody(
      onRefresh: () async {
        ref.invalidate(provider);
        try {
          await ref.read(provider.future);
        } on Object {
          // galatnya tampil di halaman
        }
      },
      children: [
        ChipRow(
          children: [
            for (final e in presets.entries)
              ChoiceTag(
                e.key,
                selected: e.key == matched,
                onTap: () => setState(
                  () => _filter = _filter.copyWith(
                    from: e.value.$1,
                    to: e.value.$2,
                  ),
                ),
              ),
            ChoiceTag(
              matched != null
                  ? 'Pilih tanggal'
                  : from == to
                  ? Fmt.date(from)
                  : '${Fmt.date(from)} – ${Fmt.date(to)}',
              icon: Icons.calendar_month_outlined,
              selected: matched == null,
              onTap: _pickRange,
            ),
          ],
        ),
        SplitRow(
          gap: 10,
          children: [
            AppInput(
              icon: Icons.search_rounded,
              hint: 'Cari no. transaksi, stasiun, pelanggan…',
              textInputAction: TextInputAction.search,
              onChanged: _onSearch,
            ),
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: AppSelect(
                    value: _filter.method,
                    options: txMethodOptions,
                    onChanged: (v) =>
                        setState(() => _filter = _filter.copyWith(method: v)),
                  ),
                ),
                Expanded(
                  child: AppSelect(
                    value: _filter.status,
                    options: txStatusOptions,
                    onChanged: (v) =>
                        setState(() => _filter = _filter.copyWith(status: v)),
                  ),
                ),
              ],
            ),
          ],
        ),
        if (data == null)
          value.hasError
              ? ErrorState(
                  message: errorMessage(value.error),
                  onRetry: () => ref.invalidate(provider),
                )
              : const LoadingState()
        else ...[
          SplitRow(
            flex: const [5, 1],
            minWidth: 800,
            children: [
              _Summary(data.summary),
              AppButton(
                'Ekspor CSV',
                icon: Icons.file_download_outlined,
                kind: ButtonKind.outline,
                loading: _exporting,
                onPressed: _export,
                expand: true,
              ),
            ],
          ),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 150),
            opacity: value.hasValue ? 1 : .6,
            child: AppCard(
              padding: EdgeInsets.zero,
              child: data.items.isEmpty
                  ? const EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'Tidak ada transaksi',
                      message: 'Coba ubah rentang tanggal atau filter.',
                    )
                  : LayoutBuilder(
                      builder: (_, c) {
                        final wide = c.maxWidth >= 640;
                        return Column(
                          children: [
                            if (wide) const _TxHeader(),
                            for (final (i, t) in data.items.indexed) ...[
                              if (i > 0) const Divider(),
                              _TxRow(t, wide: wide),
                            ],
                            const Divider(),
                            _Pager(
                              page: _filter.page,
                              data: data,
                              onPage: (p) => setState(
                                () => _filter = _filter.copyWith(page: p),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.s);
  final TransactionSummary s;

  @override
  Widget build(BuildContext context) => ResponsiveGrid(
    minWidth: 145,
    gap: 10,
    maxColumns: 4,
    equalHeight: true,
    children: [
      StatCard(
        label: 'Total lunas',
        value: Fmt.rupiah(s.total),
        icon: Icons.account_balance_wallet_outlined,
      ),
      StatCard(
        label: 'Jumlah transaksi',
        value: Fmt.number(s.count),
        icon: Icons.receipt_long_outlined,
        tone: Tone.purple,
      ),
      StatCard(
        label: 'Dari sewa',
        value: Fmt.rupiah(s.rental),
        icon: Icons.sports_esports_outlined,
        tone: Tone.success,
      ),
      StatCard(
        label: 'Dari F&B',
        value: Fmt.rupiah(s.fnb),
        icon: Icons.local_cafe_outlined,
        tone: Tone.teal,
      ),
    ],
  );
}

/// Lebar kolom tabel transaksi di tablet.
const _txFlex = [5, 5, 4, 2, 3, 3];

class _TxHeader extends StatelessWidget {
  const _TxHeader();

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.surfaceAlt,
    padding: const EdgeInsets.fromLTRB(64, 10, 14, 10),
    child: Row(
      children: [
        for (final (i, label) in const [
          'Stasiun / pelanggan',
          'No. transaksi',
          'Waktu',
          'Main',
          'Kasir',
          'Total',
        ].indexed)
          Expanded(
            flex: _txFlex[i],
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 10),
              child: Text(
                label,
                textAlign: i == 5 ? TextAlign.right : null,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.sub,
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _TxRow extends StatelessWidget {
  const _TxRow(this.t, {required this.wide});
  final Transaction t;

  /// Tampil sebagai baris tabel.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final isVoid = t.status == 'void';
    final sale = t.sessionId == null;
    final strike = isVoid
        ? const TextStyle(
            color: AppColors.muted,
            decoration: TextDecoration.lineThrough,
          )
        : null;
    final station = t.stationName.isNotEmpty
        ? t.stationName
        : sale
        ? 'Kasir F&B'
        : '-';
    final amount = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 4,
      children: [
        Text(Fmt.rupiah(t.total), style: AppText.money.merge(strike)),
        if (isVoid)
          const Pill('Batal', tone: Tone.danger)
        else
          Pill(Fmt.paymentMethod(t.paymentMethod)),
      ],
    );
    return InkWell(
      onTap: () => showTransactionDetail(context, t.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            IconTile(
              sale ? Icons.local_cafe_outlined : Icons.sports_esports_outlined,
              tone: isVoid
                  ? Tone.neutral
                  : sale
                  ? Tone.teal
                  : Tone.primary,
              size: 38,
            ),
            const SizedBox(width: 12),
            if (wide)
              ..._columns(station, strike)
            else
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        station,
                        if (t.customerName.isNotEmpty) t.customerName,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.bold.merge(strike),
                    ),
                    Text(
                      t.number,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(color: AppColors.sub),
                    ),
                    Text(
                      [
                        Fmt.dateTime(t.createdAt),
                        if (t.playSeconds > 0) Fmt.duration(t.playSeconds),
                        t.cashierName,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            if (!wide) const SizedBox(width: 10),
            if (wide) Expanded(flex: _txFlex.last, child: amount) else amount,
          ],
        ),
      ),
    );
  }

  List<Widget> _columns(String station, TextStyle? strike) {
    Widget cell(int i, String text, TextStyle style) => Expanded(
      flex: _txFlex[i],
      child: Padding(
        padding: EdgeInsets.only(left: i == 0 ? 0 : 10),
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: style,
        ),
      ),
    );
    return [
      cell(
        0,
        [station, if (t.customerName.isNotEmpty) t.customerName].join(' · '),
        AppText.bold.merge(strike),
      ),
      cell(1, t.number, AppText.caption.copyWith(color: AppColors.sub)),
      cell(2, Fmt.dateTime(t.createdAt), AppText.sub),
      cell(
        3,
        t.playSeconds > 0 ? Fmt.duration(t.playSeconds) : '–',
        AppText.sub,
      ),
      cell(4, t.cashierName, AppText.sub),
    ];
  }
}

class _Pager extends StatelessWidget {
  const _Pager({required this.page, required this.data, required this.onPage});
  final int page;
  final TxPage data;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            'Hal. $page dari ${data.totalPages} · ${Fmt.number(data.total)} transaksi',
            style: AppText.sub,
          ),
        ),
        IconButton(
          onPressed: page <= 1 ? null : () => onPage(page - 1),
          icon: const Icon(Icons.chevron_left_rounded),
          tooltip: 'Halaman sebelumnya',
        ),
        IconButton(
          onPressed: page >= data.totalPages ? null : () => onPage(page + 1),
          icon: const Icon(Icons.chevron_right_rounded),
          tooltip: 'Halaman berikutnya',
        ),
      ],
    ),
  );
}
