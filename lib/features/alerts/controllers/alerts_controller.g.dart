// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'alerts_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Banner, overlay, dan toast di atas semua layar. Bila aplikasi sedang
/// tertutup HDMI, peringatan juga dikirim sebagai Toast Android dan "waktu
/// habis" membawa aplikasi ke depan.

@ProviderFor(AlertsController)
final alertsControllerProvider = AlertsControllerProvider._();

/// Banner, overlay, dan toast di atas semua layar. Bila aplikasi sedang
/// tertutup HDMI, peringatan juga dikirim sebagai Toast Android dan "waktu
/// habis" membawa aplikasi ke depan.
final class AlertsControllerProvider
    extends $NotifierProvider<AlertsController, AlertsState> {
  /// Banner, overlay, dan toast di atas semua layar. Bila aplikasi sedang
  /// tertutup HDMI, peringatan juga dikirim sebagai Toast Android dan "waktu
  /// habis" membawa aplikasi ke depan.
  AlertsControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'alertsControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$alertsControllerHash();

  @$internal
  @override
  AlertsController create() => AlertsController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AlertsState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AlertsState>(value),
    );
  }
}

String _$alertsControllerHash() => r'b8769a7648efa758b01b464a0209078c68240d1b';

/// Banner, overlay, dan toast di atas semua layar. Bila aplikasi sedang
/// tertutup HDMI, peringatan juga dikirim sebagai Toast Android dan "waktu
/// habis" membawa aplikasi ke depan.

abstract class _$AlertsController extends $Notifier<AlertsState> {
  AlertsState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AlertsState, AlertsState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AlertsState, AlertsState>,
              AlertsState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
