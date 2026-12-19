// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tv_background_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tvBackgroundCache)
final tvBackgroundCacheProvider = TvBackgroundCacheProvider._();

final class TvBackgroundCacheProvider
    extends
        $FunctionalProvider<
          TvBackgroundCache,
          TvBackgroundCache,
          TvBackgroundCache
        >
    with $Provider<TvBackgroundCache> {
  TvBackgroundCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvBackgroundCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvBackgroundCacheHash();

  @$internal
  @override
  $ProviderElement<TvBackgroundCache> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TvBackgroundCache create(Ref ref) {
    return tvBackgroundCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TvBackgroundCache value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TvBackgroundCache>(value),
    );
  }
}

String _$tvBackgroundCacheHash() => r'8eaa9b5944172d773d9912ac1ad17f838f693e55';

/// Gambar upload versi [version]: dari disk, atau diunduh bila belum ada.
/// Gagal mengunduh = gambar terakhir yang tersimpan (bisa null), lalu dicoba
/// lagi semenit kemudian.

@ProviderFor(customTvBackground)
final customTvBackgroundProvider = CustomTvBackgroundFamily._();

/// Gambar upload versi [version]: dari disk, atau diunduh bila belum ada.
/// Gagal mengunduh = gambar terakhir yang tersimpan (bisa null), lalu dicoba
/// lagi semenit kemudian.

final class CustomTvBackgroundProvider
    extends
        $FunctionalProvider<
          AsyncValue<Uint8List?>,
          Uint8List?,
          FutureOr<Uint8List?>
        >
    with $FutureModifier<Uint8List?>, $FutureProvider<Uint8List?> {
  /// Gambar upload versi [version]: dari disk, atau diunduh bila belum ada.
  /// Gagal mengunduh = gambar terakhir yang tersimpan (bisa null), lalu dicoba
  /// lagi semenit kemudian.
  CustomTvBackgroundProvider._({
    required CustomTvBackgroundFamily super.from,
    required int super.argument,
  }) : super(
         retry: null,
         name: r'customTvBackgroundProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$customTvBackgroundHash();

  @override
  String toString() {
    return r'customTvBackgroundProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<Uint8List?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Uint8List?> create(Ref ref) {
    final argument = this.argument as int;
    return customTvBackground(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CustomTvBackgroundProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$customTvBackgroundHash() =>
    r'356f3507feea7bcd86c22c9804d2bd609a94922f';

/// Gambar upload versi [version]: dari disk, atau diunduh bila belum ada.
/// Gagal mengunduh = gambar terakhir yang tersimpan (bisa null), lalu dicoba
/// lagi semenit kemudian.

final class CustomTvBackgroundFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<Uint8List?>, int> {
  CustomTvBackgroundFamily._()
    : super(
        retry: null,
        name: r'customTvBackgroundProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// Gambar upload versi [version]: dari disk, atau diunduh bila belum ada.
  /// Gagal mengunduh = gambar terakhir yang tersimpan (bisa null), lalu dicoba
  /// lagi semenit kemudian.

  CustomTvBackgroundProvider call(int version) =>
      CustomTvBackgroundProvider._(argument: version, from: this);

  @override
  String toString() => r'customTvBackgroundProvider';
}
