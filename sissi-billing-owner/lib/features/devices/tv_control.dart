import 'package:sissi_billing_owner/core/network/api.dart';

// Cara TV berpindah antara PlayStation dan billing (padanan
// `features/devices/tvControl.ts` di web).

const tvCommands = [
  (
    key: 'ps',
    label: 'Pindah ke PlayStation',
    hint: 'Dikirim saat sesi mulai',
  ),
  (
    key: 'billing',
    label: 'Kembali ke billing',
    hint: 'Dikirim saat waktu habis atau sesi dihentikan',
  ),
  (key: 'on', label: 'Nyalakan TV', hint: 'Opsional'),
  (key: 'off', label: 'Matikan TV', hint: 'Opsional'),
];

/// '' = aplikasi di Android TV membuka input HDMI sendiri.
const tvModes = [
  (
    value: '',
    title: 'Android TV langsung',
    text: 'Sissi terpasang di TV-nya sendiri dan PS dicolok ke TV itu.',
  ),
  (
    value: 'broadlink',
    title: 'Alat IR Broadlink',
    text:
        'Sissi di STB / TV box. Tombol remote direkam dari sini. Paling mudah.',
  ),
  (
    value: 'http',
    title: 'Perintah HTTP',
    text:
        'Tasmota IR, ESPHome, Home Assistant, pengendali CEC, atau HDMI switch.',
  ),
  (
    value: 'cec',
    title: 'HDMI-CEC dari STB',
    text:
        'Tanpa alat tambahan, tapi hanya jalan di STB yang ter-root. Eksperimental.',
  ),
  (
    value: 'manual',
    title: 'Manual dengan remote',
    text: 'Layar dipindah sendiri oleh kasir atau pemain.',
  ),
];

String tvModeTitle(String mode) =>
    tvModes.where((m) => m.value == mode).firstOrNull?.title ?? '';

/// Satu tombol remote / permintaan HTTP. Bisa diubah langsung oleh form.
class TvStep {
  TvStep({this.code, this.method, this.url, this.body, this.delayMs});

  TvStep.fromJson(Json j)
    : code = j['code'] as String?,
      method = j['method'] as String?,
      url = j['url'] as String?,
      body = j['body'] as String?,
      delayMs = (j['delay_ms'] as num?)?.toInt();

  String? code;
  String? method;
  String? url;
  String? body;
  int? delayMs;

  bool get hasUrl => (url ?? '').trim().isNotEmpty;
  bool get hasCode => (code ?? '').isNotEmpty;

  Json toJson() => {
    'code': ?code,
    'method': ?method,
    'url': ?url,
    'body': ?body,
    'delay_ms': ?delayMs,
  };
}

/// Pengaturan kontrol TV sebuah perangkat. Bisa diubah langsung oleh form;
/// buat salinan dengan [TvControl.fromJson].
class TvControl {
  TvControl({
    this.mode = '',
    this.host = '',
    this.tokenSet = false,
    this.psPort = 0,
    this.stbPort = 0,
    this.powerToggle = false,
    this.wakeDelaySec = 8,
    Map<String, List<TvStep>>? commands,
  }) : commands = commands ?? {};

  factory TvControl.fromJson(Json j) => TvControl(
    mode: j['mode'] as String? ?? '',
    host: j['host'] as String? ?? '',
    tokenSet: j['token_set'] as bool? ?? false,
    psPort: (j['ps_port'] as num?)?.toInt() ?? 0,
    stbPort: (j['stb_port'] as num?)?.toInt() ?? 0,
    powerToggle: j['power_toggle'] as bool? ?? false,
    wakeDelaySec: (j['wake_delay_sec'] as num?)?.toInt() ?? 8,
    commands: {
      for (final MapEntry(:key, :value)
          in ((j['commands'] as Map?) ?? const {}).entries)
        key as String: [
          for (final s in (value as List?) ?? const [])
            TvStep.fromJson((s as Map).cast()),
        ],
    },
  );

  String mode;
  String host;
  bool tokenSet;
  int psPort;
  int stbPort;
  bool powerToggle;
  int wakeDelaySec;
  final Map<String, List<TvStep>> commands;

  /// Perintahnya dijalankan aplikasi di STB lewat alat luar.
  bool get external => mode != '' && mode != 'manual';
  bool get portsOk => psPort > 0 && stbPort > 0 && psPort != stbPort;

  List<TvStep> steps(String command) => commands[command] ??= [];

  /// Apakah [command] sudah bisa dicoba.
  bool configured(String command) => mode == 'cec'
      ? portsOk
      : steps(command).any((s) => s.hasCode || s.hasUrl);

  Json _commands() => {
    for (final e in commands.entries)
      if (e.value.where(_filled).toList() case final s when s.isNotEmpty)
        e.key: [for (final x in s) x.toJson()],
  };

  bool _filled(TvStep s) => mode == 'http' ? s.hasUrl : s.hasCode;

  /// Isi permintaan: token hanya dikirim bila diubah, langkah kosong dibuang.
  Json payload(String? token) => {
    'mode': mode,
    'host': host.trim(),
    'ps_port': psPort,
    'stb_port': stbPort,
    'power_toggle': powerToggle,
    'wake_delay_sec': wakeDelaySec,
    'commands': _commands(),
    'token': ?token?.trim(),
  };

  /// Yang kurang sebelum pengaturan berguna; null = lengkap.
  String? get problem {
    if (mode == 'broadlink' && host.trim().isEmpty) {
      return 'Isi alamat IP alat IR, atau tekan Cari alat.';
    }
    if (mode == 'cec' && !portsOk) {
      return 'Pilih port HDMI PlayStation dan STB yang berbeda.';
    }
    if (mode == 'broadlink' || mode == 'http') {
      final c = _commands();
      if (!c.containsKey('ps') || !c.containsKey('billing')) {
        return 'Atur perintah “Pindah ke PlayStation” dan “Kembali ke billing” dulu.';
      }
    }
    return null;
  }
}

/// Aplikasi TV 1.2.0 ke atas mengerti kontrol TV eksternal.
bool supportsTvControl(String appVersion) {
  final v = appVersion.split('+').first.split('.').map(int.tryParse).toList();
  if (v.length < 2 || v.contains(null)) return false;
  return v[0]! > 1 || (v[0] == 1 && v[1]! >= 2);
}
