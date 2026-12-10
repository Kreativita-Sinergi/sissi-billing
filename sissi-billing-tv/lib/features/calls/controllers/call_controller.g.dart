// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'call_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Panggilan ke kasir. State = sedang mengirim.

@ProviderFor(CallController)
final callControllerProvider = CallControllerProvider._();

/// Panggilan ke kasir. State = sedang mengirim.
final class CallControllerProvider
    extends $NotifierProvider<CallController, bool> {
  /// Panggilan ke kasir. State = sedang mengirim.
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

String _$callControllerHash() => r'740b15d73679b6d3b6be2d8a551fd38996b43298';

/// Panggilan ke kasir. State = sedang mengirim.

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

/// Keranjang "Pesan Makanan": productId → qty.

@ProviderFor(OrderCart)
final orderCartProvider = OrderCartProvider._();

/// Keranjang "Pesan Makanan": productId → qty.
final class OrderCartProvider
    extends $NotifierProvider<OrderCart, Map<String, int>> {
  /// Keranjang "Pesan Makanan": productId → qty.
  OrderCartProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'orderCartProvider',
        isAutoDispose: true,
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

String _$orderCartHash() => r'60c95a2f3af3992747adb7b0378cf717a5a04956';

/// Keranjang "Pesan Makanan": productId → qty.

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
