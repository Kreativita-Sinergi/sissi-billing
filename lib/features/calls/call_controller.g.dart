// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'call_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Panggilan ke kasir. State = sedang mengirim. Hasil tampil sebagai notice.

@ProviderFor(CallController)
final callControllerProvider = CallControllerProvider._();

/// Panggilan ke kasir. State = sedang mengirim. Hasil tampil sebagai notice.
final class CallControllerProvider
    extends $NotifierProvider<CallController, bool> {
  /// Panggilan ke kasir. State = sedang mengirim. Hasil tampil sebagai notice.
  CallControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'callControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$callControllerHash();

  @$internal
  @override
  CallController create() => CallController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$callControllerHash() => r'd6cbf71e3df0381a7b401d07012b19fafd10e559';

/// Panggilan ke kasir. State = sedang mengirim. Hasil tampil sebagai notice.

abstract class _$CallController extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Keranjang "Pesan makanan": productId → qty.

@ProviderFor(OrderCart)
final orderCartProvider = OrderCartProvider._();

/// Keranjang "Pesan makanan": productId → qty.
final class OrderCartProvider
    extends $NotifierProvider<OrderCart, Map<String, int>> {
  /// Keranjang "Pesan makanan": productId → qty.
  OrderCartProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'orderCartProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$orderCartHash();

  @$internal
  @override
  OrderCart create() => OrderCart();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, int> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, int>>(value),
    );
  }
}

String _$orderCartHash() => r'ba9cc59b3997d9777f54b67bd07961772af2a419';

/// Keranjang "Pesan makanan": productId → qty.

abstract class _$OrderCart extends $Notifier<Map<String, int>> {
  Map<String, int> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Map<String, int>, Map<String, int>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, int>, Map<String, int>>,
              Map<String, int>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
