import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

/// Keterangan versi terbaru, ditulis `scripts/publish_apk.sh` di samping APK.
const updateManifestUrl =
    'https://apibilling.sissi.id/download/sissi-billing-owner.json';

/// Isi `sissi-billing-owner.json`.
@immutable
class UpdateInfo {
  const UpdateInfo({
    required this.versionCode,
    required this.versionName,
    required this.url,
    this.size = 0,
    this.sha256 = '',
    this.notes = '',
    this.force = false,
  });

  /// `null` bila isinya tidak lengkap.
  static UpdateInfo? tryParse(Object? json) {
    if (json is! Map) return null;
    final code = json['versionCode'];
    final url = json['url'];
    if (code is! num || url is! String || url.isEmpty) return null;
    return UpdateInfo(
      versionCode: code.toInt(),
      versionName: json['versionName'] as String? ?? '',
      url: url,
      size: (json['size'] as num?)?.toInt() ?? 0,
      sha256: (json['sha256'] as String? ?? '').toLowerCase(),
      notes: json['notes'] as String? ?? '',
      force: json['force'] == true,
    );
  }

  /// `versionCode` Android (angka setelah `+` di pubspec).
  final int versionCode;
  final String versionName;
  final String url;

  /// Ukuran APK dalam byte (0 = tidak diketahui).
  final int size;

  /// Sidik SHA-256 APK (heksadesimal); kosong = hanya ukuran yang dicek.
  final String sha256;

  /// Satu baris = satu poin "Yang baru".
  final String notes;

  /// Wajib dipasang: tampil layar penuh tanpa tombol "Nanti".
  final bool force;

  bool isNewerThan(int installed) => versionCode > installed;

  /// Poin-poin "Yang baru", tanpa tanda `-`/`•` di depannya.
  List<String> get noteList => [
    for (final line in notes.split('\n'))
      if (line.trim().replaceFirst(RegExp(r'^[-•*]\s*'), '') case final l
          when l.isNotEmpty)
        l,
  ];
}

/// Versi yang sedang terpasang.
typedef InstalledVersion = ({int code, String name});

/// APK unduhan tidak cocok dengan ukuran/sidik di manifes.
class UpdateCorrupt implements Exception {
  const UpdateCorrupt();
}

/// Bagian yang menyentuh jaringan & Android — diganti di tes.
class UpdateBackend {
  UpdateBackend([Dio? dio])
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 30),
            ),
          );

  final Dio _dio;
  static const _ch = MethodChannel('sissi_billing_owner/native');

  bool get supported => !kIsWeb && Platform.isAndroid;

  Future<InstalledVersion> installedVersion() async {
    final p = await PackageInfo.fromPlatform();
    return (code: int.tryParse(p.buildNumber) ?? 0, name: p.version);
  }

  Future<UpdateInfo?> fetchLatest() async {
    final res = await _dio.get<String>(
      updateManifestUrl,
      queryParameters: {'t': DateTime.now().millisecondsSinceEpoch},
      options: Options(responseType: ResponseType.plain),
    );
    return UpdateInfo.tryParse(jsonDecode(res.data ?? ''));
  }

  /// Unduh ke cache/updates/ (lihat `res/xml/update_paths.xml`). Berkas dari
  /// unduhan sebelumnya dipakai lagi; [verify] yang menentukan utuh tidaknya.
  Future<String> download(
    UpdateInfo info,
    void Function(int received, int total) onProgress,
    CancelToken cancel,
  ) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
    await dir.create(recursive: true);
    final file = File(
      '${dir.path}/sissi-billing-owner-${info.versionCode}.apk',
    );
    if (file.existsSync()) return file.path;
    // Hapus APK versi lain yang tertinggal.
    await for (final f in dir.list()) {
      if (f.path != file.path) await f.delete();
    }
    final part = File('${file.path}.part');
    await _dio.download(
      info.url,
      part.path,
      cancelToken: cancel,
      options: Options(receiveTimeout: const Duration(minutes: 5)),
      onReceiveProgress: (got, total) =>
          onProgress(got, total > 0 ? total : info.size),
    );
    return (await part.rename(file.path)).path;
  }

  /// Cocokkan ukuran dan sidik SHA-256 dengan manifes. Berkas yang tidak
  /// cocok dihapus supaya unduhan berikutnya mulai dari awal.
  Future<void> verify(UpdateInfo info, String path) async {
    final file = File(path);
    var ok = !(info.size > 0 && await file.length() != info.size);
    if (ok && info.sha256.isNotEmpty) {
      ok = (await sha256.bind(file.openRead()).first).toString() == info.sha256;
    }
    if (!ok) {
      if (file.existsSync()) await file.delete();
      throw const UpdateCorrupt();
    }
  }

  /// "started", "permission", atau "error" (lihat `ApkInstaller.kt`).
  Future<String> install(String path) async =>
      await _ch.invokeMethod<String>('installApk', {'path': path}) ?? 'error';
}

final updateBackendProvider = Provider<UpdateBackend>((ref) => UpdateBackend());

enum UpdatePhase {
  /// Tidak ada pembaruan (atau belum diperiksa).
  none,
  available,
  downloading,

  /// Mencocokkan ukuran & sidik SHA-256 berkas unduhan.
  verifying,

  /// APK sudah diperiksa; layar pemasangan sudah/akan dibuka.
  ready,

  /// Menunggu izin "Instal aplikasi tak dikenal" diberikan di Setelan.
  needsPermission,
  failed,
}

enum UpdateFailure {
  /// Unduhan putus atau server tidak bisa dihubungi.
  network,

  /// Berkas tidak cocok dengan ukuran/sidik di manifes.
  corrupt,

  /// Layar pemasangan Android tidak bisa dibuka.
  install,
}

@immutable
class UpdateState {
  const UpdateState({
    this.phase = UpdatePhase.none,
    this.info,
    this.installedName = '',
    this.received = 0,
    this.total = 0,
    this.installing = false,
    this.failure,
    this.dismissed = false,
  });

  final UpdatePhase phase;
  final UpdateInfo? info;

  /// Nama versi yang terpasang, mis. "1.0.2".
  final String installedName;

  /// Byte yang sudah diunduh dari [total].
  final int received;
  final int total;

  /// Layar pemasangan Android sedang terbuka.
  final bool installing;
  final UpdateFailure? failure;

  /// Pengguna menekan "Nanti".
  final bool dismissed;

  double get progress => total > 0 ? (received / total).clamp(0, 1) : 0;

  /// Dialog pembaruan perlu tampil.
  bool get prompt => phase != UpdatePhase.none && !dismissed;

  UpdateState copyWith({
    UpdatePhase? phase,
    int? received,
    int? total,
    bool? installing,
    UpdateFailure? failure,
    bool? dismissed,
  }) => UpdateState(
    phase: phase ?? this.phase,
    info: info,
    installedName: installedName,
    received: received ?? this.received,
    total: total ?? this.total,
    installing: installing ?? this.installing,
    failure: failure ?? this.failure,
    dismissed: dismissed ?? this.dismissed,
  );
}

enum CheckResult { available, upToDate, failed }

/// Pembaruan di dalam aplikasi: periksa versi di server, unduh APK, periksa
/// sidiknya, lalu buka layar pemasangan Android.
class UpdateController extends Notifier<UpdateState> {
  CancelToken? _cancel;
  String? _apk;

  UpdateBackend get _backend => ref.read(updateBackendProvider);

  @override
  UpdateState build() {
    ref.onDispose(() => _cancel?.cancel());
    return const UpdateState();
  }

  /// Diam-diam bila gagal; hasilnya untuk tombol "Periksa pembaruan".
  Future<CheckResult> check({bool manual = false}) async {
    if (!_backend.supported) return CheckResult.upToDate;
    if (state.phase
        case UpdatePhase.downloading ||
            UpdatePhase.verifying ||
            UpdatePhase.ready) {
      if (manual) state = state.copyWith(dismissed: false);
      return CheckResult.available;
    }
    try {
      final (info, installed) = (
        await _backend.fetchLatest(),
        await _backend.installedVersion(),
      );
      if (info == null || !info.isNewerThan(installed.code)) {
        return CheckResult.upToDate;
      }
      final same = state.info?.versionCode == info.versionCode;
      // "Nanti" berlaku untuk versi itu sampai aplikasi dibuka lagi, kecuali
      // diperiksa manual atau pembaruannya wajib.
      state = UpdateState(
        phase: UpdatePhase.available,
        info: info,
        installedName: installed.name,
        dismissed: same && state.dismissed && !manual && !info.force,
      );
      return CheckResult.available;
    } on Object catch (e) {
      debugPrint('Cek pembaruan gagal: $e');
      return CheckResult.failed;
    }
  }

  Future<void> download() async {
    final info = state.info;
    if (info == null) return;
    if (state.phase case UpdatePhase.downloading || UpdatePhase.verifying) {
      return;
    }
    state = state.copyWith(
      phase: UpdatePhase.downloading,
      received: 0,
      total: info.size,
      installing: false,
    );
    final cancel = _cancel = CancelToken();
    try {
      final apk = await _backend.download(info, (got, total) {
        if (state.phase == UpdatePhase.downloading) {
          state = state.copyWith(received: got, total: total);
        }
      }, cancel);
      if (cancel.isCancelled) return;
      state = state.copyWith(phase: UpdatePhase.verifying);
      await _backend.verify(info, apk);
      _apk = apk;
    } on Object catch (e) {
      if (cancel.isCancelled) return;
      debugPrint('Unduh pembaruan gagal: $e');
      _apk = null;
      state = state.copyWith(
        phase: UpdatePhase.failed,
        failure: e is UpdateCorrupt
            ? UpdateFailure.corrupt
            : UpdateFailure.network,
      );
      return;
    }
    state = state.copyWith(
      phase: UpdatePhase.ready,
      received: state.total,
    );
    await install();
  }

  Future<void> install() async {
    final apk = _apk;
    if (apk == null) return download();
    state = state.copyWith(installing: true);
    final res = await _backend.install(apk);
    state = switch (res) {
      'started' => state.copyWith(phase: UpdatePhase.ready),
      'permission' => state.copyWith(
        phase: UpdatePhase.needsPermission,
        installing: false,
      ),
      _ => state.copyWith(
        phase: UpdatePhase.failed,
        failure: UpdateFailure.install,
        installing: false,
      ),
    };
  }

  /// Kembali ke aplikasi: dari Setelan (coba pasang lagi bila izin tadi
  /// diminta) atau dari layar pemasangan yang dibatalkan.
  Future<void> resumed() async {
    if (state.dismissed) return;
    if (state.phase == UpdatePhase.needsPermission) {
      await install();
    } else if (state.phase == UpdatePhase.ready && state.installing) {
      state = state.copyWith(installing: false);
    }
  }

  /// Hentikan unduhan; dialog tetap tampil (juga untuk pembaruan wajib).
  void cancel() {
    _cancel?.cancel();
    if (state.phase case UpdatePhase.downloading || UpdatePhase.verifying) {
      state = state.copyWith(phase: UpdatePhase.available, received: 0);
    }
  }

  /// Tunda pembaruan yang tidak wajib.
  void later() {
    if (state.info?.force ?? false) return;
    _cancel?.cancel();
    final phase = switch (state.phase) {
      UpdatePhase.downloading ||
      UpdatePhase.verifying ||
      UpdatePhase.failed => UpdatePhase.available,
      final p => p,
    };
    state = state.copyWith(phase: phase, dismissed: true, installing: false);
  }
}

final updateProvider = NotifierProvider<UpdateController, UpdateState>(
  UpdateController.new,
);

/// "6,4 MB" — satu angka di belakang koma, gaya Indonesia.
String formatMb(int bytes) =>
    '${(bytes / 1048576).toStringAsFixed(1).replaceAll('.', ',')} MB';
