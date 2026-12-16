import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/features/payment/member_picker.dart';

enum MemberSort {
  name('Nama'),
  balance('Saldo terbesar'),
  spent('Belanja terbanyak'),
  recent('Terakhir datang');

  const MemberSort(this.label);
  final String label;
}

List<Member> filterMembers(List<Member> all, String query, MemberSort sort) {
  int visit(Member m) => m.lastVisit?.millisecondsSinceEpoch ?? 0;
  return all.where((m) => memberMatches(m, query)).toList()..sort(
    (a, b) => switch (sort) {
      MemberSort.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      MemberSort.balance => b.balance.compareTo(a.balance),
      MemberSort.spent => b.totalSpent.compareTo(a.totalSpent),
      MemberSort.recent => visit(b).compareTo(visit(a)),
    },
  );
}

/// Nominal cepat isi ulang: (dibayar, bonus).
const topupPresets = [
  (50000, 0),
  (100000, 10000),
  (200000, 25000),
  (300000, 50000),
];

String ledgerTypeLabel(String t) => switch (t) {
  'topup' => 'Isi ulang',
  'payment' => 'Bayar',
  'refund' => 'Refund',
  _ => 'Koreksi',
};

String timeKindLabel(String k) => switch (k) {
  'buy' => 'Beli waktu',
  'use' => 'Dipakai main',
  'return' => 'Sisa kembali',
  'adjust' => 'Koreksi',
  'void' => 'Pembelian dibatalkan',
  _ => k,
};

final memberDetailProvider = FutureProvider.autoDispose
    .family<MemberDetail, String>((ref, id) {
      ref.watch(refreshSignal('members'));
      return ref.watch(apiProvider).get('/members/$id', MemberDetail.fromJson);
    });

final memberPointsProvider = FutureProvider.autoDispose
    .family<List<MemberPointLedger>, String>((ref, id) {
      ref.watch(refreshSignal('members'));
      return ref
          .watch(apiProvider)
          .list('/members/$id/points', MemberPointLedger.fromJson);
    });

/// Muat ulang daftar & rincian member setelah perubahan.
void refreshMembers(WidgetRef ref) {
  ref.read(refreshSignal('members').notifier).bump();
  ref.invalidate(membersProvider);
}
