// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pc_native.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pcNative)
final pcNativeProvider = PcNativeProvider._();

final class PcNativeProvider
    extends $FunctionalProvider<PcNative, PcNative, PcNative>
    with $Provider<PcNative> {
  PcNativeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pcNativeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pcNativeHash();

  @$internal
  @override
  $ProviderElement<PcNative> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PcNative create(Ref ref) {
    return pcNative(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PcNative value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PcNative>(value),
    );
  }
}

String _$pcNativeHash() => r'c3adb7fbbd3066788fed580c774722ae3a546fda';
