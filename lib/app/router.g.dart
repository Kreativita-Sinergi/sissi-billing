// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'router.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Rute sepenuhnya mengikuti [AppPhase] dari DeviceController, didahului
/// langkah izin overlay ([OverlayGate]) saat pertama kali aplikasi dibuka.

@ProviderFor(router)
final routerProvider = RouterProvider._();

/// Rute sepenuhnya mengikuti [AppPhase] dari DeviceController, didahului
/// langkah izin overlay ([OverlayGate]) saat pertama kali aplikasi dibuka.

final class RouterProvider
    extends $FunctionalProvider<GoRouter, GoRouter, GoRouter>
    with $Provider<GoRouter> {
  /// Rute sepenuhnya mengikuti [AppPhase] dari DeviceController, didahului
  /// langkah izin overlay ([OverlayGate]) saat pertama kali aplikasi dibuka.
  RouterProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'routerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$routerHash();

  @$internal
  @override
  $ProviderElement<GoRouter> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  GoRouter create(Ref ref) {
    return router(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(GoRouter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<GoRouter>(value),
    );
  }
}

String _$routerHash() => r'801df51d4d214c4c1f3bf66b25753183964dc456';
