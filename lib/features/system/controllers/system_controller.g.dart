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

String _$systemEffectsHash() => r'a1d6948b88bb8ad81483cd536adba7d9f2bb806a';

/// Prompt sekali-tampil izin "Tampilkan di atas aplikasi lain" setelah TV
/// terpasang. `true` = layar harus menampilkan dialog penjelasan.

@ProviderFor(OverlayPrompt)
final overlayPromptProvider = OverlayPromptProvider._();

/// Prompt sekali-tampil izin "Tampilkan di atas aplikasi lain" setelah TV
/// terpasang. `true` = layar harus menampilkan dialog penjelasan.
final class OverlayPromptProvider
    extends $NotifierProvider<OverlayPrompt, bool> {
  /// Prompt sekali-tampil izin "Tampilkan di atas aplikasi lain" setelah TV
  /// terpasang. `true` = layar harus menampilkan dialog penjelasan.
  OverlayPromptProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'overlayPromptProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$overlayPromptHash();

  @$internal
  @override
  OverlayPrompt create() => OverlayPrompt();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$overlayPromptHash() => r'c5d96dcaa199761c6ea7e6fc53c1a751e92c55fb';

/// Prompt sekali-tampil izin "Tampilkan di atas aplikasi lain" setelah TV
/// terpasang. `true` = layar harus menampilkan dialog penjelasan.

abstract class _$OverlayPrompt extends $Notifier<bool> {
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
