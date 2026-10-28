// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tv_native.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tvNative)
final tvNativeProvider = TvNativeProvider._();

final class TvNativeProvider
    extends $FunctionalProvider<TvNative, TvNative, TvNative>
    with $Provider<TvNative> {
  TvNativeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvNativeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvNativeHash();

  @$internal
  @override
  $ProviderElement<TvNative> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TvNative create(Ref ref) {
    return tvNative(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TvNative value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TvNative>(value),
    );
  }
}

String _$tvNativeHash() => r'82ddcbf25017f2c4a121d3c09f991cc7c89271c4';
