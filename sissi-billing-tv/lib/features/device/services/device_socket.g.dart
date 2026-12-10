// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_socket.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(deviceSocket)
final deviceSocketProvider = DeviceSocketProvider._();

final class DeviceSocketProvider
    extends $FunctionalProvider<DeviceSocket, DeviceSocket, DeviceSocket>
    with $Provider<DeviceSocket> {
  DeviceSocketProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceSocketProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceSocketHash();

  @$internal
  @override
  $ProviderElement<DeviceSocket> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DeviceSocket create(Ref ref) {
    return deviceSocket(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceSocket value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceSocket>(value),
    );
  }
}

String _$deviceSocketHash() => r'34d3d2a93ead88808a41218ff6c4ec696db668a0';
