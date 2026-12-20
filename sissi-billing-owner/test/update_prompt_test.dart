import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/update/app_update.dart';
import 'package:sissi_billing_owner/shared/widgets/update_prompt.dart';

class _Backend extends UpdateBackend {
  _Backend({required this.force});
  final bool force;
  final hold = Completer<void>();

  @override
  bool get supported => true;
  @override
  Future<InstalledVersion> installedVersion() async => (code: 3, name: '1.1.0');
  @override
  Future<UpdateInfo?> fetchLatest() async => UpdateInfo(
    versionCode: 4,
    versionName: '1.2.0',
    url: 'https://x/a.apk',
    size: 6710886,
    notes: 'Cetak struk lebih cepat\nLaporan shift baru',
    force: force,
  );
  @override
  Future<String> download(
    UpdateInfo info,
    void Function(int, int) onProgress,
    CancelToken cancel,
  ) async {
    onProgress(5662310, 6710886);
    await hold.future;
    return '/a.apk';
  }

  @override
  Future<void> verify(UpdateInfo info, String path) async {}
  @override
  Future<String> install(String path) async => 'started';
}

Future<_Backend> _pump(WidgetTester tester, {required bool force}) async {
  tester.view
    ..physicalSize = const Size(400, 860)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final b = _Backend(force: force);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [updateBackendProvider.overrideWithValue(b)],
      child: const MaterialApp(
        home: UpdatePrompt(child: Scaffold(body: Text('layar'))),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return b;
}

void main() {
  testWidgets('wajib: layar penuh, versi, poin, kemajuan MB, Batal', (
    tester,
  ) async {
    final b = await _pump(tester, force: true);
    expect(find.text('Perbarui untuk melanjutkan'), findsOneWidget);
    expect(find.text('Terpasang 1.1.0 · Terbaru 1.2.0'), findsOneWidget);
    expect(find.text('6,4 MB'), findsOneWidget);
    expect(find.text('Cetak struk lebih cepat'), findsOneWidget);
    expect(find.text('Laporan shift baru'), findsOneWidget);
    expect(find.text('Nanti'), findsNothing);
    // Menutupi aplikasi sepenuhnya.
    expect(find.text('layar').hitTestable(), findsNothing);

    await tester.tap(find.text('Unduh pembaruan'));
    await tester.pump();
    expect(find.text('5,4 MB dari 6,4 MB · 84%'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pump();
    expect(find.text('Unduh pembaruan'), findsOneWidget);

    b.hold.complete();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('biasa: kartu dengan tombol Nanti', (tester) async {
    final b = await _pump(tester, force: false);
    expect(find.text('Versi baru tersedia'), findsOneWidget);
    await tester.tap(find.text('Nanti'));
    await tester.pumpAndSettle();
    expect(find.text('Versi baru tersedia'), findsNothing);
    b.hold.complete();
    await tester.pumpWidget(const SizedBox());
  });
}
