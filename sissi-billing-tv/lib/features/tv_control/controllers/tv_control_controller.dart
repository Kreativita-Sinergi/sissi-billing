import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/network/api_exception.dart';
import 'package:sissi_billing_tv/features/alerts/controllers/alerts_controller.dart';
import 'package:sissi_billing_tv/features/device/services/device_service.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';
import 'package:sissi_billing_tv/features/tv_control/services/tv_driver.dart';

part 'tv_control_controller.g.dart';

/// Mengendalikan TV dari STB / TV box. Perintah dijalankan satu per satu;
/// perpindahan layar yang sudah basi (mis. sesi keburu dihentikan) dilewati.
@Riverpod(keepAlive: true)
class TvControlController extends _$TvControlController {
  Future<void> _queue = Future.value();
  String? _desired;
  int _seq = 0;

  /// Perkiraan keadaan TV dari perintah terakhir; null = belum diketahui.
  bool? _tvOn;

  static const _retryDelay = Duration(seconds: 2);

  @override
  TvControl build() => const TvControl();

  TvDriver get _driver => ref.read(tvDriverProvider);

  bool get isExternal => state.isExternal;

  /// TV terakhir disuruh menampilkan PlayStation.
  bool get onConsole => isExternal && _desired == TvCommand.ps;

  /// Pengaturan terbaru dari server.
  void configure(TvControl control) {
    if (control == state) return;
    if (control.mode != state.mode) {
      _desired = null;
      _tvOn = null;
      _seq++;
    }
    state = control;
  }

  Future<T> _enqueue<T>(Future<T> Function() task) {
    final result = _queue.then((_) => task());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  /// Pindahkan layar TV ke PlayStation atau billing.
  Future<void> show(String command) {
    _desired = command;
    final seq = ++_seq;
    return _enqueue(() => _show(command, seq));
  }

  Future<void> _show(String command, int seq) async {
    if (seq != _seq) return;
    final control = state;
    // Urutan menu Source tidak diulang: langkah pertamanya mungkin sudah jalan.
    final retry = (control.commands[command]?.length ?? 1) <= 1;
    for (var attempt = 0; ; attempt++) {
      try {
        await _driver.run(control, command);
        return;
      } on TvControlException catch (e) {
        if (!retry || attempt >= 2) return _autoFailed(command, e);
      }
      await Future<void>.delayed(_retryDelay);
      if (seq != _seq) return;
    }
  }

  /// Nyalakan / matikan TV. [manual]: kasir menekan tombolnya sendiri, jadi
  /// selalu dikirim walau perkiraan keadaan TV berkata lain.
  Future<void> power({required bool on, required bool manual}) async {
    if (!isExternal) {
      throw const TvControlException(
        'Kontrol TV belum diatur. Buka Perangkat → Input & kontrol TV.',
      );
    }
    final command = on ? TvCommand.on : TvCommand.off;
    var woke = false;
    try {
      await _enqueue(() async {
        // Remote dengan satu tombol daya: jangan membalik keadaan yang benar.
        if (state.powerToggle && !manual && (_tvOn ?? true) == on) return;
        await _driver.run(state, command);
        woke = on && _tvOn != true;
        _tvOn = on;
      });
    } on TvControlException catch (e) {
      if (!manual) return _autoFailed(command, e);
      rethrow;
    }
    if (woke) unawaited(_restoreInput());
  }

  /// TV baru menyala: tunggu siap, lalu pilih layar yang seharusnya tampil.
  Future<void> _restoreInput() => _enqueue(() async {
    await Future<void>.delayed(Duration(seconds: state.wakeDelaySec));
    final target = _desired ??= TvCommand.billing;
    await _show(target, _seq);
  });

  Future<void> _autoFailed(String command, TvControlException e) async {
    final message = '${TvCommand.label(command)} gagal: ${e.message}';
    ref.read(alertsControllerProvider.notifier).toast(message);
    await reply(TvControlResult(ok: false, message: message));
  }

  /// Permintaan kasir: coba perintah, rekam tombol remote, atau cari alat.
  Future<void> handle({
    required String id,
    required String action,
    required String command,
    required TvControl control,
  }) async {
    TvControlResult result;
    try {
      result = switch (action) {
        'run' => await _enqueue(() async {
          await _driver.run(control, command);
          return const TvControlResult(ok: true, message: 'Perintah terkirim');
        }),
        'learn' => await _enqueue(
          () async => TvControlResult(
            ok: true,
            code: await _driver.broadlink.learn(control.host),
          ),
        ),
        'discover' => TvControlResult(
          ok: true,
          devices: await _driver.broadlink.discover(),
        ),
        _ => const TvControlResult(
          ok: false,
          message: 'Perintah tidak dikenal. Perbarui aplikasi TV.',
        ),
      };
    } on TvControlException catch (e) {
      result = TvControlResult(ok: false, message: e.message);
    } on Object {
      result = const TvControlResult(
        ok: false,
        message: 'Perintah ke TV gagal dijalankan.',
      );
    }
    await reply(result.copyWith(id: id));
  }

  Future<void> reply(TvControlResult result) async {
    try {
      await ref.read(deviceServiceProvider).reportTvControl(result);
    } on ApiException {
      // Jaringan putus: kasir melihat "tidak menjawab".
    }
  }
}
