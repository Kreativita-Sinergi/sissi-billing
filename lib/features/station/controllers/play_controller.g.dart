// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'play_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Aksi "Mulai Main": pindah ke input HDMI tempat PlayStation tersambung.

@ProviderFor(PlayController)
final playControllerProvider = PlayControllerProvider._();

/// Aksi "Mulai Main": pindah ke input HDMI tempat PlayStation tersambung.
final class PlayControllerProvider
    extends $NotifierProvider<PlayController, void> {
  /// Aksi "Mulai Main": pindah ke input HDMI tempat PlayStation tersambung.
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

String _$playControllerHash() => r'c356c4cfa8b5b43077b315b971a41ddbc210ffb0';

/// Aksi "Mulai Main": pindah ke input HDMI tempat PlayStation tersambung.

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
