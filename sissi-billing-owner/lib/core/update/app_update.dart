import 'dart:async';
import 'dart:convert';
import 'dart:io';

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
  final String notes;

  /// Wajib dipasang: tombol "Nanti" disembunyikan.
  final bool force;

  bool isNewerThan(int installed) => versionCode > installed;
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

  Future<int> installedVersionCode() async =>
      int.tryParse((await PackageInfo.fromPlatform()).buildNumber) ?? 0;

  Future<UpdateInfo?> fetchLatest() async {
    final res = await _dio.get<String>(
      updateManifestUrl,
      queryParameters: {'t': DateTime.now().millisecondsSinceEpoch},
      options: Options(responseType: ResponseType.plain),
    );
    return UpdateInfo.tryParse(jsonDecode(res.data ?? ''));
  }

  /// Unduh ke cache/updates/ (lihat `res/xml/update_paths.xml`). Berkas yang
  /// sudah utuh dari unduhan sebelumnya dipakai lagi.
  Future<String> download(
    UpdateInfo info,
    void Function(double progress) onProgress,
    CancelToken cancel,
  ) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
    await dir.create(recursive: true);
    final file = File(
      '${dir.path}/sissi-billing-owner-${info.versionCode}.apk',
    );
    if (info.size > 0 && file.existsSync() && file.lengthSync() == info.size) {
      return file.path;
    }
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
      onReceiveProgress: (got, total) {
        final all = total > 0 ? total : info.size;
        if (all > 0) onProgress((got / all).clamp(0, 1));
      },
    );
    if (info.size > 0 && part.lengthSync() != info.size) {
      await part.delete();
      throw const FileSystemException('Unduhan tidak lengkap');
    }
    return (await part.rename(file.path)).path;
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

  /// APK siap; layar pemasangan sudah/akan dibuka.
  ready,

  /// Menunggu izin "Instal aplikasi tak dikenal" diberikan di Setelan.
  needsPermission,
  failed,
}

@immutable
class UpdateState {
  const UpdateState({
    this.phase = UpdatePhase.none,
    this.info,
    this.progress = 0,
    this.dismissed = false,
  });

  final UpdatePhase phase;
  final UpdateInfo? info;
  final double progress;

  /// Pengguna menekan "Nanti".
  final bool dismissed;

  /// Dialog pembaruan perlu tampil.
  bool get prompt => phase != UpdatePhase.none && !dismissed;

  UpdateState copyWith({
    UpdatePhase? phase,
    double? progress,
    bool? dismissed,
  }) => UpdateState(
    phase: phase ?? this.phase,
    info: info,
    progress: progress ?? this.progress,
    dismissed: dismissed ?? this.dismissed,
  );
}

enum CheckResult { available, upToDate, failed }

/// Pembaruan di dalam aplikasi: periksa versi di server, unduh APK, buka
/// layar pemasangan Android.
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
    if (state.phase case UpdatePhase.downloading || UpdatePhase.ready) {
      if (manual) state = state.copyWith(dismissed: false);
      return CheckResult.available;
    }
    try {
      final (info, installed) = (
        await _backend.fetchLatest(),
        await _backend.installedVersionCode(),
      );
      if (info == null || !info.isNewerThan(installed)) {
        return CheckResult.upToDate;
      }
      final same = state.info?.versionCode == info.versionCode;
      // "Nanti" berlaku untuk versi itu sampai aplikasi dibuka lagi, kecuali
      // diperiksa manual atau pembaruannya wajib.
      state = UpdateState(
        phase: UpdatePhase.available,
        info: info,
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
    if (info == null || state.phase == UpdatePhase.downloading) return;
    state = state.copyWith(phase: UpdatePhase.downloading, progress: 0);
    final cancel = _cancel = CancelToken();
    try {
      _apk = await _backend.download(info, (p) {
        if (state.phase == UpdatePhase.downloading) {
          state = state.copyWith(progress: p);
        }
      }, cancel);
    } on Object catch (e) {
      if (cancel.isCancelled) return;
      debugPrint('Unduh pembaruan gagal: $e');
      state = state.copyWith(phase: UpdatePhase.failed);
      return;
    }
    state = state.copyWith(phase: UpdatePhase.ready, progress: 1);
    await install();
  }

  Future<void> install() async {
    final apk = _apk;
    if (apk == null) return download();
    final res = await _backend.install(apk);
    state = state.copyWith(
      phase: switch (res) {
        'started' => UpdatePhase.ready,
        'permission' => UpdatePhase.needsPermission,
        _ => UpdatePhase.failed,
      },
    );
  }

  /// Kembali dari Setelan: coba pasang lagi bila izin tadi diminta.
  Future<void> resumed() async {
    if (state.phase == UpdatePhase.needsPermission && !state.dismissed) {
      await install();
    }
  }

  void later() {
    if (state.info?.force ?? false) return;
    _cancel?.cancel();
    final phase = switch (state.phase) {
      UpdatePhase.downloading || UpdatePhase.failed => UpdatePhase.available,
      final p => p,
    };
    state = state.copyWith(phase: phase, dismissed: true);
  }
}

final updateProvider = NotifierProvider<UpdateController, UpdateState>(
  UpdateController.new,
);
