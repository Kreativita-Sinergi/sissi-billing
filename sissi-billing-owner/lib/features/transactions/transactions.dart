import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';

// Filter, pengambilan data, dan ekspor. Padanan `transactions.ts` di web.

const txPageSize = 20;

@immutable
class TxFilter {
  const TxFilter({
    required this.from,
    required this.to,
    this.search = '',
    this.method = '',
    this.status = '',
    this.page = 1,
  });

  factory TxFilter.today() {
    final t = Fmt.isoDate(DateTime.now());
    return TxFilter(from: t, to: t);
  }

  /// YYYY-MM-DD (jam lokal).
  final String from;
  final String to;
  final String search;
  final String method;
  final String status;
  final int page;

  /// Selain pindah halaman, perubahan filter selalu kembali ke halaman 1.
  TxFilter copyWith({
    String? from,
    String? to,
    String? search,
    String? method,
    String? status,
    int page = 1,
  }) => TxFilter(
    from: from ?? this.from,
    to: to ?? this.to,
    search: search ?? this.search,
    method: method ?? this.method,
    status: status ?? this.status,
    page: page,
  );

  @override
  bool operator ==(Object other) =>
      other is TxFilter &&
      other.from == from &&
      other.to == to &&
      other.search == search &&
      other.method == method &&
      other.status == status &&
      other.page == page;

  @override
  int get hashCode => Object.hash(from, to, search, method, status, page);
}

typedef TxPage = ({
  List<Transaction> items,
  int total,
  int totalPages,
  TransactionSummary summary,
});

Future<TxPage> fetchTxPage(
  Api api,
  TxFilter f, {
  int limit = txPageSize,
}) async {
  String? some(String s) => s.isEmpty ? null : s;
  final res = await api.paged(
    '/transactions',
    Transaction.fromJson,
    params: {
      'from': f.from,
      'to': f.to,
      'search': some(f.search),
      'method': some(f.method),
      'status': some(f.status),
      'page': f.page,
      'limit': limit,
    },
  );
  final total = res.pagination?.total ?? res.items.length;
  final pages = res.pagination?.totalPages ?? 0;
  return (
    items: res.items,
    total: total,
    totalPages: pages > 0 ? pages : (total / limit).ceil().clamp(1, 1 << 30),
    summary: res.summary == null
        ? const TransactionSummary()
        : TransactionSummary.fromJson(res.summary!),
  );
}

/// Semua transaksi sesuai filter (untuk ekspor), diambil per 200.
Future<List<Transaction>> fetchAllTx(Api api, TxFilter f) async {
  final out = <Transaction>[];
  for (var page = 1; ; page++) {
    final res = await fetchTxPage(api, f.copyWith(page: page), limit: 200);
    out.addAll(res.items);
    if (page >= res.totalPages || res.items.isEmpty) return out;
  }
}

List<List<Object?>> txCsvRows(List<Transaction> items) => [
  const [
    'No. Transaksi', 'Waktu', 'Stasiun', 'Pelanggan', //
    'Lama main (menit)', 'Sewa', 'F&B', 'Diskon', 'Pajak', 'Total',
    'Metode', 'Status', 'Kasir',
  ],
  for (final t in items)
    [
      t.number,
      Fmt.dateTime(t.createdAt),
      t.stationName,
      t.customerName,
      (t.playSeconds / 60).round(),
      t.rentalAmount,
      t.fnbAmount,
      t.discount,
      t.tax,
      t.total,
      Fmt.paymentMethod(t.paymentMethod),
      if (t.status == 'void') 'Batal' else 'Lunas',
      t.cashierName,
    ],
];

const txMethodOptions = {
  '': 'Semua metode',
  'cash': 'Tunai',
  'qris': 'QRIS',
  'transfer': 'Transfer',
  'debit': 'Kartu Debit',
  'balance': 'Saldo Member',
};

const txStatusOptions = {
  '': 'Semua status',
  'paid': 'Lunas',
  'void': 'Dibatalkan',
};

/// Pilihan rentang cepat: label → (dari, sampai).
Map<String, (String, String)> txDatePresets([DateTime? at]) {
  final now = at ?? DateTime.now();
  String ago(int n) => Fmt.isoDate(DateTime(now.year, now.month, now.day - n));
  return {
    'Hari ini': (ago(0), ago(0)),
    'Kemarin': (ago(1), ago(1)),
    '7 hari': (ago(6), ago(0)),
    '30 hari': (ago(29), ago(0)),
    'Bulan ini': (Fmt.isoDate(DateTime(now.year, now.month)), ago(0)),
  };
}

final txPageProvider = FutureProvider.autoDispose.family<TxPage, TxFilter>((
  ref,
  f,
) {
  ref
    ..cacheFor(const Duration(minutes: 1))
    ..watch(refreshSignal('transactions'));
  return fetchTxPage(ref.watch(apiProvider), f);
});

final txDetailProvider = FutureProvider.autoDispose.family<Transaction, String>(
  (ref, id) {
    ref.watch(refreshSignal('transactions'));
    return ref
        .watch(apiProvider)
        .get('/transactions/$id', Transaction.fromJson);
  },
);
