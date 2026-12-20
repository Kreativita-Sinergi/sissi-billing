import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_tv/core/update/app_update.dart';
import 'package:sissi_billing_tv/core/update/update_prompt.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/device_view_state.dart';
import 'package:sissi_billing_tv/features/device/models/ws_event.dart';

class _Device extends DeviceController {
  _Device(this.initial);
  final DeviceViewState initial;
  @override
  DeviceViewState build() => initial;
  void set(DeviceViewState s) => state = s;
}

class _Backend extends UpdateBackend {
  @override
  bool get supported => true;
  @override
  Future<InstalledVersion> installedVersion() async => (code: 3, name: '1.2.1');
  @override
  Future<UpdateInfo?> fetchLatest() async => const UpdateInfo(
    versionCode: 4,
    versionName: '1.3.0',
    url: 'https://x/a.apk',
    size: 52 * 1048576,
    notes: 'Jam sesi lebih akurat\nPerbaikan remote',
  );
  @override
  Future<String> download(
    UpdateInfo info,
    void Function(int, int) onProgress,
    CancelToken cancel,
  ) async => '/a.apk';
  @override
  Future<void> verify(UpdateInfo info, String path) async {}
  @override
  Future<String> install(String path) async => 'started';
}

DeviceViewState _view(String status) {
  final d =
      (WsEvent.parse(
                File('test/fixtures/ws_state_running.json').readAsStringSync(),
              )
              as StateEvent)
          .state;
  return DeviceViewState(
    phase: AppPhase.ready,
    device: d.copyWith(station: d.station!.copyWith(status: status)),
  );
}

void main() {
  testWidgets('tampil saat stasiun kosong, sembunyi saat dipakai', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1920, 1080)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final device = _Device(_view(StationStatus.running));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceControllerProvider.overrideWith(() => device),
          updateBackendProvider.overrideWithValue(_Backend()),
        ],
        child: const MaterialApp(
          home: UpdatePrompt(child: Scaffold(body: Text('layar'))),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 21));
    await tester.pump();
    // Sedang main: tidak diganggu.
    expect(find.text('Versi baru tersedia'), findsNothing);

    device.set(_view(StationStatus.idle));
    await tester.pumpAndSettle();
    expect(find.text('Versi baru tersedia'), findsOneWidget);
    expect(find.text('Terpasang 1.2.1 · Terbaru 1.3.0'), findsOneWidget);
    expect(find.text('52,0 MB'), findsOneWidget);
    expect(find.text('Jam sesi lebih akurat'), findsOneWidget);
    expect(find.text('Perbaikan remote'), findsOneWidget);

    // KEMBALI (Esc di tes) = Nanti.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Versi baru tersedia'), findsNothing);

    await tester.pumpWidget(const SizedBox());
  });
}
