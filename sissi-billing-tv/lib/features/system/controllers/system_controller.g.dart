// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'system_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Efek sistem yang mengikuti status aplikasi:
/// - layar tetap menyala selama aplikasi di depan (wakelock);
/// - foreground service "Sissi Billing aktif" selama TV terpasang;
/// - tarik state saat aplikasi kembali ke depan.

@ProviderFor(systemEffects)
final systemEffectsProvider = SystemEffectsProvider._();

/// Efek sistem yang mengikuti status aplikasi:
/// - layar tetap menyala selama aplikasi di depan (wakelock);
/// - foreground service "Sissi Billing aktif" selama TV terpasang;
/// - tarik state saat aplikasi kembali ke depan.

final class SystemEffectsProvider extends $FunctionalProvider<void, void, void>
    with $Provider<void> {
  /// Efek sistem yang mengikuti status aplikasi:
  /// - layar tetap menyala selama aplikasi di depan (wakelock);
  /// - foreground service "Sissi Billing aktif" selama TV terpasang;
  /// - tarik state saat aplikasi kembali ke depan.
  SystemEffectsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'systemEffectsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$systemEffectsHash();

  @$internal
  @override
  $ProviderElement<void> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  void create(Ref ref) {
    return systemEffects(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$systemEffectsHash() => r'dcaf3f5d64861464841ab9c6a4d0a56720e78779';

/// Langkah pertama setelah aplikasi dipasang: minta izin overlay sebelum
/// memilih server, supaya layar Waktu Habis & hitung mundur bisa tampil di
/// atas game sejak hari pertama. Android tidak memberi izin ini saat
/// instalasi — harus diaktifkan di Pengaturan (atau lewat
/// `scripts/install_tv.sh`, yang memberikannya via adb).

@ProviderFor(OverlayPermission)
final overlayPermissionProvider = OverlayPermissionProvider._();

/// Langkah pertama setelah aplikasi dipasang: minta izin overlay sebelum
/// memilih server, supaya layar Waktu Habis & hitung mundur bisa tampil di
/// atas game sejak hari pertama. Android tidak memberi izin ini saat
/// instalasi — harus diaktifkan di Pengaturan (atau lewat
/// `scripts/install_tv.sh`, yang memberikannya via adb).
final class OverlayPermissionProvider
    extends $NotifierProvider<OverlayPermission, OverlayGate> {
  /// Langkah pertama setelah aplikasi dipasang: minta izin overlay sebelum
  /// memilih server, supaya layar Waktu Habis & hitung mundur bisa tampil di
  /// atas game sejak hari pertama. Android tidak memberi izin ini saat
  /// instalasi — harus diaktifkan di Pengaturan (atau lewat
  /// `scripts/install_tv.sh`, yang memberikannya via adb).
  OverlayPermissionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'overlayPermissionProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$overlayPermissionHash();

  @$internal
  @override
  OverlayPermission create() => OverlayPermission();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OverlayGate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OverlayGate>(value),
    );
  }
}

String _$overlayPermissionHash() => r'b814c9299441c5d40827941578017adbca77e5e0';

/// Langkah pertama setelah aplikasi dipasang: minta izin overlay sebelum
/// memilih server, supaya layar Waktu Habis & hitung mundur bisa tampil di
/// atas game sejak hari pertama. Android tidak memberi izin ini saat
/// instalasi — harus diaktifkan di Pengaturan (atau lewat
/// `scripts/install_tv.sh`, yang memberikannya via adb).

abstract class _$OverlayPermission extends $Notifier<OverlayGate> {
  OverlayGate build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<OverlayGate, OverlayGate>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<OverlayGate, OverlayGate>,
              OverlayGate,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
