import 'package:sissi_billing_owner/core/models/models.dart';

const _suspendCodes = {
  'TENANT_SUSPENDED', 'SUSPENDED', 'TRIAL_EXPIRED', //
  'SUBSCRIPTION_EXPIRED', 'TENANT_INACTIVE',
};
final _suspendText = RegExp(
  'ditangguhkan|suspend|dibekukan|masa coba.*(habis|berakhir)|langganan.*(habis|berakhir|nonaktif)|rental.*nonaktif',
  caseSensitive: false,
);

/// 403 karena rental ditangguhkan (bukan sekadar "hanya pemilik").
bool isSuspendedError(int status, String? code, String message) =>
    status == 403 &&
    ((code != null && _suspendCodes.contains(code.toUpperCase())) ||
        _suspendText.hasMatch(message));

/// Status akses rental, sama dengan aturan server: `suspended`, `trial`,
/// `trial_expired`, `active`, `subscription_expired`. Tanggal yang sudah lewat
/// tetap dihitung karena data tersimpan bisa basi.
String tenantAccess(Tenant t, [DateTime? at]) {
  final now = at ?? DateTime.now();
  bool passed(DateTime? d) => d != null && !d.isAfter(now);
  if (t.isPlatform) return 'active';
  if (t.status == 'suspended' || t.access == 'suspended') return 'suspended';
  if (t.access == 'trial_expired' || t.access == 'subscription_expired') {
    return t.access!;
  }
  if (t.status == 'trial') {
    return passed(t.trialEndsAt) ? 'trial_expired' : 'trial';
  }
  if (passed(t.paidUntil)) return 'subscription_expired';
  return t.access ?? 'active';
}

/// Sisa hari (dibulatkan ke atas, min. 0); null bila kosong.
int? daysUntil(DateTime? end, [DateTime? at]) {
  if (end == null) return null;
  final ms = end.difference(at ?? DateTime.now()).inMilliseconds;
  return ms <= 0 ? 0 : (ms / Duration.millisecondsPerDay).ceil();
}

String trialLabel(int? days) => switch (days) {
  null => 'Masa coba gratis sedang berjalan',
  <= 0 => 'Masa coba gratis berakhir hari ini',
  _ => 'Masa coba gratis: $days hari lagi',
};

/// "Trial · 5 hari lagi" dsb. untuk kartu rental.
String accessLabel(Tenant t) => switch (tenantAccess(t)) {
  'suspended' => 'Nonaktif',
  'trial_expired' => 'Trial habis',
  'subscription_expired' => 'Langganan habis',
  'trial' => switch (daysUntil(t.trialEndsAt) ?? t.daysLeft) {
    null => 'Trial',
    final d => 'Trial · $d hari lagi',
  },
  _ => 'Aktif',
};
