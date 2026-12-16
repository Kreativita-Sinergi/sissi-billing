// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'session_watcher.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Pengawas waktu yang tetap jalan saat HDMI di depan: memicu peringatan
/// dan "waktu habis" dari hitungan lokal, kalau-kalau pesan WebSocket
/// terlambat atau terlewat. Juga memindahkan TV ke HDMI PlayStation saat sesi
/// mulai dan kembali ke Sissi saat sesi dihentikan.

@ProviderFor(sessionWatcher)
final sessionWatcherProvider = SessionWatcherProvider._();

/// Pengawas waktu yang tetap jalan saat HDMI di depan: memicu peringatan
/// dan "waktu habis" dari hitungan lokal, kalau-kalau pesan WebSocket
/// terlambat atau terlewat. Juga memindahkan TV ke HDMI PlayStation saat sesi
/// mulai dan kembali ke Sissi saat sesi dihentikan.

final class SessionWatcherProvider extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Pengawas waktu yang tetap jalan saat HDMI di depan: memicu peringatan
  /// dan "waktu habis" dari hitungan lokal, kalau-kalau pesan WebSocket
  /// terlambat atau terlewat. Juga memindahkan TV ke HDMI PlayStation saat sesi
  /// mulai dan kembali ke Sissi saat sesi dihentikan.
  SessionWatcherProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sessionWatcherProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sessionWatcherHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return sessionWatcher(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$sessionWatcherHash() => r'ce611a7f419a7dbf1819aa1f7f1a0e7a8aaf4906';
