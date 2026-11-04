// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pc_controller.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Otak aplikasi PC: daftar, pasang, state, potret offline. Koneksi realtime
/// ada di [PcLink], pesan & perintah kasir di [PcEvents].

@ProviderFor(PcController)
final pcControllerProvider = PcControllerProvider._();

/// Otak aplikasi PC: daftar, pasang, state, potret offline. Koneksi realtime
/// ada di [PcLink], pesan & perintah kasir di [PcEvents].
final class PcControllerProvider
    extends $NotifierProvider<PcController, PcViewState> {
  /// Otak aplikasi PC: daftar, pasang, state, potret offline. Koneksi realtime
  /// ada di [PcLink], pesan & perintah kasir di [PcEvents].
  PcControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pcControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pcControllerHash();

  @$internal
  @override
  PcController create() => PcController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PcViewState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PcViewState>(value),
    );
  }
}

String _$pcControllerHash() => r'bb3df502381324935998255914eb1d27f426313d';

/// Otak aplikasi PC: daftar, pasang, state, potret offline. Koneksi realtime
/// ada di [PcLink], pesan & perintah kasir di [PcEvents].

abstract class _$PcController extends $Notifier<PcViewState> {
  PcViewState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PcViewState, PcViewState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PcViewState, PcViewState>,
              PcViewState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
