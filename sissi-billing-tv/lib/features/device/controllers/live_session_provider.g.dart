// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'live_session_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Detak satu detik untuk lapisan UI (rata ke awal detik). Tidak pernah
/// memicu pengambilan data ulang.

@ProviderFor(ticker)
final tickerProvider = TickerProvider._();

/// Detak satu detik untuk lapisan UI (rata ke awal detik). Tidak pernah
/// memicu pengambilan data ulang.

final class TickerProvider
    extends
        $FunctionalProvider<AsyncValue<DateTime>, DateTime, Stream<DateTime>>
    with $FutureModifier<DateTime>, $StreamProvider<DateTime> {
  /// Detak satu detik untuk lapisan UI (rata ke awal detik). Tidak pernah
  /// memicu pengambilan data ulang.
  TickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tickerHash();

  @$internal
  @override
  $StreamProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<DateTime> create(Ref ref) {
    return ticker(ref);
  }
}

String _$tickerHash() => r'facde2e947d8bc1c05dd902a8a4ab962eb64e17d';

/// Sesi yang sedang tampil, dihitung ulang setiap detik dari potret server.

@ProviderFor(liveSession)
final liveSessionProvider = LiveSessionProvider._();

/// Sesi yang sedang tampil, dihitung ulang setiap detik dari potret server.

final class LiveSessionProvider
    extends $FunctionalProvider<LiveSession?, LiveSession?, LiveSession?>
    with $Provider<LiveSession?> {
  /// Sesi yang sedang tampil, dihitung ulang setiap detik dari potret server.
  LiveSessionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'liveSessionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$liveSessionHash();

  @$internal
  @override
  $ProviderElement<LiveSession?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LiveSession? create(Ref ref) {
    return liveSession(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LiveSession? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LiveSession?>(value),
    );
  }
}

String _$liveSessionHash() => r'6d94675cc43315afdc329fb70b9cf1af3aad58db';

/// Jam dinding server sekarang (untuk jam di layar).

@ProviderFor(wallClock)
final wallClockProvider = WallClockProvider._();

/// Jam dinding server sekarang (untuk jam di layar).

final class WallClockProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// Jam dinding server sekarang (untuk jam di layar).
  WallClockProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'wallClockProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$wallClockHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return wallClock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$wallClockHash() => r'629059744d3d74751593d7d1d3be1038222c91f7';
