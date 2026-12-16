// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'play_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Pindah ke input HDMI tempat PlayStation tersambung: otomatis saat sesi
/// mulai, atau lewat tombol "Mulai Main".

@ProviderFor(PlayController)
final playControllerProvider = PlayControllerProvider._();

/// Pindah ke input HDMI tempat PlayStation tersambung: otomatis saat sesi
/// mulai, atau lewat tombol "Mulai Main".
final class PlayControllerProvider
    extends $NotifierProvider<PlayController, void> {
  /// Pindah ke input HDMI tempat PlayStation tersambung: otomatis saat sesi
  /// mulai, atau lewat tombol "Mulai Main".
  PlayControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'playControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$playControllerHash();

  @$internal
  @override
  PlayController create() => PlayController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$playControllerHash() => r'f924280b9b9943c135c2ab7b40fcc1a4b5407de1';

/// Pindah ke input HDMI tempat PlayStation tersambung: otomatis saat sesi
/// mulai, atau lewat tombol "Mulai Main".

abstract class _$PlayController extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
