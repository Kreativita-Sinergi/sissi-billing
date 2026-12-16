import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/storage/local_store.dart';

enum AppSound { call, warning, timeup, success }

final soundProvider = Provider<SoundPlayer>(
  (ref) => SoundPlayer(ref.watch(localStoreProvider)),
);

/// Bunyi notifikasi (berkas sama dengan web). Bisa dimatikan di Pengaturan.
class SoundPlayer {
  SoundPlayer(this._store);
  final LocalStore _store;
  final _players = <AppSound, AudioPlayer>{};

  void play(AppSound s, {bool force = false}) {
    if (!force && !_store.soundEnabled) return;
    unawaited(_play(s));
  }

  Future<void> _play(AppSound s) async {
    try {
      final p = _players[s] ??= AudioPlayer();
      await p.stop();
      await p.play(AssetSource('sounds/${s.name}.wav'));
    } on Object {
      // bunyi hanya pelengkap
    }
  }
}
