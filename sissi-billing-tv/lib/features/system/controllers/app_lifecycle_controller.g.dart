// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_lifecycle_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Status siklus hidup aplikasi (di depan / tertutup HDMI).

@ProviderFor(AppLifecycleController)
final appLifecycleControllerProvider = AppLifecycleControllerProvider._();

/// Status siklus hidup aplikasi (di depan / tertutup HDMI).
final class AppLifecycleControllerProvider
    extends $NotifierProvider<AppLifecycleController, AppLifecycleState> {
  /// Status siklus hidup aplikasi (di depan / tertutup HDMI).
  AppLifecycleControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appLifecycleControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appLifecycleControllerHash();

  @$internal
  @override
  AppLifecycleController create() => AppLifecycleController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AppLifecycleState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AppLifecycleState>(value),
    );
  }
}

String _$appLifecycleControllerHash() =>
    r'fa39077ba5447e79c46a2c4bcae1b6d1bde742bf';

/// Status siklus hidup aplikasi (di depan / tertutup HDMI).

abstract class _$AppLifecycleController extends $Notifier<AppLifecycleState> {
  AppLifecycleState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AppLifecycleState, AppLifecycleState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AppLifecycleState, AppLifecycleState>,
              AppLifecycleState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
