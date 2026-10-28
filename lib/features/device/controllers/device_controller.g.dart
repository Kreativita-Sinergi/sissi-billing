// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Otak aplikasi TV: pendaftaran, pemasangan, state layar, WebSocket dengan
/// sambung ulang bertahap, dan polling cadangan.
///
/// Setiap alur (boot, ganti server) membawa nomor [_generation]; hasil alur
/// lama yang terlambat datang diabaikan.

@ProviderFor(DeviceController)
final deviceControllerProvider = DeviceControllerProvider._();

/// Otak aplikasi TV: pendaftaran, pemasangan, state layar, WebSocket dengan
/// sambung ulang bertahap, dan polling cadangan.
///
/// Setiap alur (boot, ganti server) membawa nomor [_generation]; hasil alur
/// lama yang terlambat datang diabaikan.
final class DeviceControllerProvider
    extends $NotifierProvider<DeviceController, DeviceViewState> {
  /// Otak aplikasi TV: pendaftaran, pemasangan, state layar, WebSocket dengan
  /// sambung ulang bertahap, dan polling cadangan.
  ///
  /// Setiap alur (boot, ganti server) membawa nomor [_generation]; hasil alur
  /// lama yang terlambat datang diabaikan.
  DeviceControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'deviceControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$deviceControllerHash();

  @$internal
  @override
  DeviceController create() => DeviceController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DeviceViewState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DeviceViewState>(value),
    );
  }
}

String _$deviceControllerHash() => r'b2f43e2aa865e185c7c159b44335772242455434';

/// Otak aplikasi TV: pendaftaran, pemasangan, state layar, WebSocket dengan
/// sambung ulang bertahap, dan polling cadangan.
///
/// Setiap alur (boot, ganti server) membawa nomor [_generation]; hasil alur
/// lama yang terlambat datang diabaikan.

abstract class _$DeviceController extends $Notifier<DeviceViewState> {
  DeviceViewState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DeviceViewState, DeviceViewState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DeviceViewState, DeviceViewState>,
              DeviceViewState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
