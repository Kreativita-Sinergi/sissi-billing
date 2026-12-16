import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/features/devices/tv_control.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

/// Perangkat + pengaturan kontrol TV-nya yang belum ada di model [Device].
class DeviceEntry {
  DeviceEntry.fromJson(Json json)
    : device = Device.fromJson(json),
      control = (json['tv_control'] as Map?)?.cast();

  final Device device;

  /// JSON `tv_control`; null pada server lama yang belum mengenalnya.
  final Json? control;

  bool get isPc => device.kind == 'pc';
  bool get isPaired => device.stationId != null;
  String get noun => isPc ? 'PC' : 'TV';

  /// Nama input HDMI yang dibuka saat main, atau cara kontrol TV-nya.
  String get inputLabel {
    final mode = control?['mode'] as String? ?? '';
    if (mode.isNotEmpty) return tvModeTitle(mode);
    final inputs = device.hdmiInputs;
    final picked = inputs.where((i) => i.id == device.hdmiInputId).firstOrNull;
    if (picked != null) return picked.label;
    return device.hdmiInputId.isEmpty && inputs.isNotEmpty
        ? 'Otomatis (${inputs.first.label})'
        : 'Otomatis';
  }

  /// Ringkasan spesifikasi PC, mis. "Intel i5 · 16 GB · RTX 3060".
  String get specsSummary {
    final s = device.specs;
    final parts = [
      if (s != null) ...[
        s.cpu,
        if (s.ramGb > 0) '${s.ramGb.round()} GB',
        s.gpu,
      ],
    ].where((x) => x.isNotEmpty);
    return parts.isEmpty ? '-' : parts.join(' · ');
  }
}

final FutureProvider<List<DeviceEntry>> deviceEntriesProvider =
    FutureProvider.autoDispose<List<DeviceEntry>>((ref) {
      ref
        ..cacheFor()
        ..watch(refreshSignal('devices'));
      return ref.watch(apiProvider).list('/devices', DeviceEntry.fromJson);
    });

/// Riwayat panggilan TV (semua status). Ikut dimuat ulang saat daftar
/// panggilan terbuka berubah, mis. ditangani dari perangkat kasir lain.
final FutureProvider<List<DeviceCall>> callHistoryProvider =
    FutureProvider.autoDispose<List<DeviceCall>>((ref) {
      ref
        ..cacheFor()
        ..watch(refreshSignal('calls'))
        ..watch(realtimeProvider.select((s) => s.openCalls));
      return ref.watch(apiProvider).list('/calls', DeviceCall.fromJson);
    });

/// Jalankan aksi perangkat: toast sukses/gagal, lalu muat ulang daftar
/// perangkat dan stasiun (nama & status TV tampil juga di monitor).
Future<bool> runDevice(
  BuildContext context,
  Future<Object?> Function(Api api) fn,
  String success,
) async {
  final c = ProviderScope.containerOf(context, listen: false);
  try {
    await fn(c.read(apiProvider));
    Toast.success(success);
    c
      ..invalidate(deviceEntriesProvider)
      ..invalidate(devicesProvider);
    unawaited(c.read(realtimeProvider.notifier).refresh());
    return true;
  } on ApiException catch (e) {
    Toast.error('Gagal', e.message);
    return false;
  }
}

/// [runDevice] setelah pengguna menyetujui.
Future<void> confirmDevice(
  BuildContext context,
  Future<Object?> Function(Api api) fn,
  String success, {
  required String title,
  required String message,
  required String label,
  bool danger = false,
}) async {
  final ok = await confirm(
    context,
    title: title,
    message: message,
    confirmLabel: label,
    danger: danger,
  );
  if (ok && context.mounted) await runDevice(context, fn, success);
}

/// Kirim perintah jarak jauh ke PC warnet; selain mengunci perlu konfirmasi.
Future<void> sendPcCommand(
  BuildContext context,
  Device d,
  String command,
) async {
  Future<Object?> send(Api api) =>
      api.post('/devices/${d.id}/command', {'command': command});
  final (label, message, done) = switch (command) {
    'unlock' => (
      'Buka',
      'PC terbuka TANPA sesi dan tanpa tagihan — hanya untuk perawatan. Kunci lagi setelah selesai.',
      'PC dibuka untuk perawatan',
    ),
    'logoff' => (
      'Keluarkan akun',
      'Semua aplikasi di PC ditutup dan akun Windows keluar.',
      'Akun Windows sedang keluar',
    ),
    'restart' => (
      'Restart',
      'Pekerjaan yang belum disimpan di PC akan hilang.',
      'PC sedang dinyalakan ulang',
    ),
    'shutdown' => (
      'Matikan',
      'PC dimatikan. Nyalakan lagi dengan tombol power.',
      'PC sedang dimatikan',
    ),
    _ => ('Kunci', '', 'PC dikunci'),
  };
  if (command == 'lock') {
    await runDevice(context, send, done);
    return;
  }
  await confirmDevice(
    context,
    send,
    done,
    title: '$label ${d.name}?',
    message: message,
    label: label,
    danger: command != 'unlock',
  );
}
