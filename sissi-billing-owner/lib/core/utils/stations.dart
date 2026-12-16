import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/utils/package_window.dart';
import 'package:sissi_billing_owner/shared/widgets/tone.dart';

// Satu rental bisa punya stasiun PlayStation (`console`) dan PC warnet (`pc`).

/// Kelas stasiun untuk tarif & paket, per jenis.
const stationClasses = {
  'console': ['PS5', 'PS4', 'PS3', 'Xbox', 'Nintendo Switch'],
  'pc': ['PC Reguler', 'PC VIP', 'PC Streaming'],
};
const kindLabel = {'console': 'PlayStation', 'pc': 'PC warnet'};
const scopeLabel = {
  'all': 'PlayStation & PC',
  'console': 'PlayStation saja',
  'pc': 'PC warnet saja',
};

/// Nama perangkat klien untuk jenis stasiun: TV atau PC.
String deviceNoun(String kind) => kind == 'pc' ? 'PC' : 'TV';

extension StationX on Station {
  bool get isPc => kind == 'pc';
  bool get isBusy => status == 'running' || status == 'paused';

  /// Dipakai pelanggan, termasuk waktu habis & menunggu bayar.
  bool get isOccupied => isBusy || status == 'ended';
}

/// Jenis stasiun yang menyala di rental DAN boleh diatur akun ini.
bool stationAllowed(String kind, User? user, Settings? settings) {
  final enabled = kind == 'pc'
      ? settings?.enablePc ?? true
      : settings?.enableConsole ?? true;
  final scope = user == null || user.role == 'owner'
      ? 'all'
      : user.stationScope;
  return enabled && (scope == 'all' || scope == kind);
}

/// Paket aktif untuk konsol tertentu ('' = semua konsol), urut durasi.
/// [at]: hanya yang boleh dimulai saat itu.
List<RentalPackage> packagesFor(
  List<RentalPackage> all,
  String consoleType, {
  DateTime? at,
}) =>
    all
        .where(
          (p) =>
              p.isActive &&
              (p.consoleType.isEmpty || p.consoleType == consoleType) &&
              (at == null || p.isOpenAt(at)),
        )
        .toList()
      ..sort((a, b) => a.durationMinutes.compareTo(b.durationMinutes));

String statusLabel(String s) => switch (s) {
  'idle' => 'Kosong',
  'running' => 'Sedang Main',
  'paused' => 'Dijeda',
  'ended' => 'Waktu Habis',
  'maintenance' => 'Perawatan',
  _ => s,
};

Tone statusTone(String s) => switch (s) {
  'idle' => Tone.primary,
  'running' => Tone.success,
  'paused' => Tone.warning,
  'ended' => Tone.danger,
  _ => Tone.neutral,
};

String callKindLabel(String k) => switch (k) {
  'help' => 'Minta bantuan',
  'order' => 'Pesan makanan',
  'extend' => 'Tambah waktu',
  'other' => 'Lainnya',
  _ => k,
};

/// Pesan dari TV sering sudah diawali jenisnya ("Tambah waktu: 1 Jam").
String callText(DeviceCall c) {
  final kind = callKindLabel(c.kind);
  if (c.message.isEmpty) return kind;
  return c.message.toLowerCase().startsWith(kind.toLowerCase())
      ? c.message
      : '$kind: ${c.message}';
}
