import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/features/device/services/device_service.dart';

part 'tv_background_controller.g.dart';

/// Gambar background upload di disk, satu berkas per versi. TV tetap bisa
/// menampilkannya setelah dinyalakan ulang walau server belum terjangkau.
class TvBackgroundCache {
  TvBackgroundCache(this._dir);

  final Future<Directory> Function() _dir;
  static const _prefix = 'tv-background-';

  Future<File> _file(int version) async =>
      File('${(await _dir()).path}/$_prefix$version');

  Future<Uint8List?> read(int version) async {
    final f = await _file(version);
    return f.existsSync() ? f.readAsBytes() : null;
  }

  /// Simpan versi baru dan buang versi lama.
  Future<void> write(int version, Uint8List bytes) async {
    final f = await _file(version);
    await f.writeAsBytes(bytes, flush: true);
    for (final old in _others(f.parent, keep: f.path)) {
      await old.delete();
    }
  }

  /// Gambar yang terakhir tersimpan (versi apa pun), atau null.
  Future<Uint8List?> latest() async {
    final files = _others(await _dir())
      ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files.isEmpty ? null : files.first.readAsBytes();
  }

  List<File> _others(Directory dir, {String? keep}) => dir.existsSync()
      ? dir
            .listSync()
            .whereType<File>()
            .where(
              (f) =>
                  f.path != keep && f.uri.pathSegments.last.startsWith(_prefix),
            )
            .toList()
      : <File>[];
}

@Riverpod(keepAlive: true)
TvBackgroundCache tvBackgroundCache(Ref ref) => TvBackgroundCache(() async {
  final dir = Directory(
    '${(await getApplicationSupportDirectory()).path}/backgrounds',
  );
  await dir.create(recursive: true);
  return dir;
});

/// Gambar upload versi [version]: dari disk, atau diunduh bila belum ada.
/// Gagal mengunduh = gambar terakhir yang tersimpan (bisa null), lalu dicoba
/// lagi semenit kemudian.
@riverpod
Future<Uint8List?> customTvBackground(Ref ref, int version) async {
  final cache = ref.watch(tvBackgroundCacheProvider);
  final cached = await cache.read(version);
  if (cached != null) return cached;
  try {
    final bytes = await ref
        .read(deviceServiceProvider)
        .fetchTvBackground(version);
    await cache.write(version, bytes);
    return bytes;
  } on Object {
    final retry = Timer(const Duration(minutes: 1), ref.invalidateSelf);
    ref.onDispose(retry.cancel);
    return cache.latest();
  }
}
