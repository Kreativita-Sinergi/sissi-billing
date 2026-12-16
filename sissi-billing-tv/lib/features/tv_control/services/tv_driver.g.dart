// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tv_driver.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tvDriver)
final tvDriverProvider = TvDriverProvider._();

final class TvDriverProvider
    extends $FunctionalProvider<TvDriver, TvDriver, TvDriver>
    with $Provider<TvDriver> {
  TvDriverProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvDriverProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvDriverHash();

  @$internal
  @override
  $ProviderElement<TvDriver> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TvDriver create(Ref ref) {
    return tvDriver(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TvDriver value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TvDriver>(value),
    );
  }
}

String _$tvDriverHash() => r'0fa7782f00c26c9a383fff8509b84770e12a8170';
