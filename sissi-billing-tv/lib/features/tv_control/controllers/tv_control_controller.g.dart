// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tv_control_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Mengendalikan TV dari STB / TV box. Perintah dijalankan satu per satu;
/// perpindahan layar yang sudah basi (mis. sesi keburu dihentikan) dilewati.

@ProviderFor(TvControlController)
final tvControlControllerProvider = TvControlControllerProvider._();

/// Mengendalikan TV dari STB / TV box. Perintah dijalankan satu per satu;
/// perpindahan layar yang sudah basi (mis. sesi keburu dihentikan) dilewati.
final class TvControlControllerProvider
    extends $NotifierProvider<TvControlController, TvControl> {
  /// Mengendalikan TV dari STB / TV box. Perintah dijalankan satu per satu;
  /// perpindahan layar yang sudah basi (mis. sesi keburu dihentikan) dilewati.
  TvControlControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tvControlControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tvControlControllerHash();

  @$internal
  @override
  TvControlController create() => TvControlController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TvControl value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TvControl>(value),
    );
  }
}

String _$tvControlControllerHash() =>
    r'1c9dec8935b09567cf62468caf0b83111da92a56';

/// Mengendalikan TV dari STB / TV box. Perintah dijalankan satu per satu;
/// perpindahan layar yang sudah basi (mis. sesi keburu dihentikan) dilewati.

abstract class _$TvControlController extends $Notifier<TvControl> {
  TvControl build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TvControl, TvControl>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TvControl, TvControl>,
              TvControl,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
