// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ui_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Detak 1 detik untuk hitung mundur, jam, dan aturan kunci offline.

@ProviderFor(ticker)
final tickerProvider = TickerProvider._();

/// Detak 1 detik untuk hitung mundur, jam, dan aturan kunci offline.

final class TickerProvider
    extends
        $FunctionalProvider<AsyncValue<DateTime>, DateTime, Stream<DateTime>>
    with $FutureModifier<DateTime>, $StreamProvider<DateTime> {
  /// Detak 1 detik untuk hitung mundur, jam, dan aturan kunci offline.
  TickerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tickerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tickerHash();

  @$internal
  @override
  $StreamProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<DateTime> create(Ref ref) {
    return ticker(ref);
  }
}

String _$tickerHash() => r'171d87f6c7507043b49e1fa41eef30fa9237b0ac';

/// Waktu lokal sekarang (ikut [ticker]).

@ProviderFor(now)
final nowProvider = NowProvider._();

/// Waktu lokal sekarang (ikut [ticker]).

final class NowProvider
    extends $FunctionalProvider<DateTime, DateTime, DateTime>
    with $Provider<DateTime> {
  /// Waktu lokal sekarang (ikut [ticker]).
  NowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'nowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$nowHash();

  @$internal
  @override
  $ProviderElement<DateTime> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime create(Ref ref) {
    return now(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime>(value),
    );
  }
}

String _$nowHash() => r'e85804882bbe994e8f77e1c654c813fe6e60601a';

/// Kunci atau buka, dihitung ulang tiap detik dari potret server terakhir.

@ProviderFor(lockDecision)
final lockDecisionProvider = LockDecisionProvider._();

/// Kunci atau buka, dihitung ulang tiap detik dari potret server terakhir.

final class LockDecisionProvider
    extends $FunctionalProvider<LockDecision, LockDecision, LockDecision>
    with $Provider<LockDecision> {
  /// Kunci atau buka, dihitung ulang tiap detik dari potret server terakhir.
  LockDecisionProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lockDecisionProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lockDecisionHash();

  @$internal
  @override
  $ProviderElement<LockDecision> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LockDecision create(Ref ref) {
    return lockDecision(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LockDecision value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LockDecision>(value),
    );
  }
}

String _$lockDecisionHash() => r'3b06ab9f75e462e34fe662c47790483db6d226f8';

/// Pesan yang masih berlaku (belum lewat `until`).

@ProviderFor(activeNotice)
final activeNoticeProvider = ActiveNoticeProvider._();

/// Pesan yang masih berlaku (belum lewat `until`).

final class ActiveNoticeProvider
    extends $FunctionalProvider<PcNotice?, PcNotice?, PcNotice?>
    with $Provider<PcNotice?> {
  /// Pesan yang masih berlaku (belum lewat `until`).
  ActiveNoticeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'activeNoticeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$activeNoticeHash();

  @$internal
  @override
  $ProviderElement<PcNotice?> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PcNotice? create(Ref ref) {
    return activeNotice(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PcNotice? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PcNotice?>(value),
    );
  }
}

String _$activeNoticeHash() => r'8aab8dca655200021611feb243a652128ddfe832';

/// Panel lengkap terbuka (hanya saat sesi berjalan).

@ProviderFor(PanelOpen)
final panelOpenProvider = PanelOpenProvider._();

/// Panel lengkap terbuka (hanya saat sesi berjalan).
final class PanelOpenProvider extends $NotifierProvider<PanelOpen, bool> {
  /// Panel lengkap terbuka (hanya saat sesi berjalan).
  PanelOpenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'panelOpenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$panelOpenHash();

  @$internal
  @override
  PanelOpen create() => PanelOpen();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$panelOpenHash() => r'e28a8b008bb1af247546d379e6ff7953cef348ef';

/// Panel lengkap terbuka (hanya saat sesi berjalan).

abstract class _$PanelOpen extends $Notifier<bool> {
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

/// Layar admin (setelah PIN benar) sedang terbuka.

@ProviderFor(AdminOpen)
final adminOpenProvider = AdminOpenProvider._();

/// Layar admin (setelah PIN benar) sedang terbuka.
final class AdminOpenProvider extends $NotifierProvider<AdminOpen, bool> {
  /// Layar admin (setelah PIN benar) sedang terbuka.
  AdminOpenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'adminOpenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$adminOpenHash();

  @$internal
  @override
  AdminOpen create() => AdminOpen();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$adminOpenHash() => r'5b91e85319d8ba14a66dadcd08f11a9ffa4cef3b';

/// Layar admin (setelah PIN benar) sedang terbuka.

abstract class _$AdminOpen extends $Notifier<bool> {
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

/// Bentuk jendela yang seharusnya sekarang.

@ProviderFor(windowMode)
final windowModeProvider = WindowModeProvider._();

/// Bentuk jendela yang seharusnya sekarang.

final class WindowModeProvider
    extends $FunctionalProvider<WindowMode, WindowMode, WindowMode>
    with $Provider<WindowMode> {
  /// Bentuk jendela yang seharusnya sekarang.
  WindowModeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'windowModeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$windowModeHash();

  @$internal
  @override
  $ProviderElement<WindowMode> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  WindowMode create(Ref ref) {
    return windowMode(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(WindowMode value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<WindowMode>(value),
    );
  }
}

String _$windowModeHash() => r'ce19496ea7d8503803b18fa696b99b3ede31961e';
