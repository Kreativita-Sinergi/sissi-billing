// Merender setiap layar pada kanvas TV 1920×1080 (DPR 1.0 dan 2.0) dengan
// font asli, untuk menangkap overflow tata letak tanpa emulator.
//
// Set `SCREENSHOT_DIR=/path` untuk menyimpan tangkapan layar PNG.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sissi_billing_tv/app/app.dart';
import 'package:sissi_billing_tv/core/storage/local_store.dart';
import 'package:sissi_billing_tv/features/device/controllers/device_controller.dart';
import 'package:sissi_billing_tv/features/device/controllers/live_session_provider.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/device/models/device_view_state.dart';
import 'package:sissi_billing_tv/features/device/models/ws_event.dart';
import 'package:sissi_billing_tv/features/setup/models/discovered_server.dart';
import 'package:sissi_billing_tv/features/setup/services/discovery_service.dart';
import 'package:sissi_billing_tv/features/station/controllers/tv_background_controller.dart';

class _FakeDevice extends DeviceController {
  _FakeDevice(this.initial);
  final DeviceViewState initial;

  /// Server yang dipilih lewat layar pilih server.
  String? connectedTo;

  @override
  DeviceViewState build() => initial;

  @override
  void openSetup() => state = state.copyWith(phase: AppPhase.setup);

  @override
  Future<void> connectTo(String serverUrl) async {
    connectedTo = serverUrl;
    state = state.copyWith(serverUrl: serverUrl, phase: AppPhase.pairing);
  }
}

class _FakeDiscovery extends DiscoveryService {
  @override
  Stream<DiscoveredServer> discover({Duration timeout = Duration.zero}) =>
      Stream.fromIterable(const [
        DiscoveredServer(
          name: 'Sissi Game Center',
          host: '192.168.1.20',
          port: 8080,
        ),
        DiscoveredServer(
          name: 'Sissi Cabang 2',
          host: '192.168.1.31',
          port: 8080,
        ),
      ]);

  @override
  Future<bool> probe(String serverUrl) async => true;
}

Future<void> _loadFonts() async {
  final jakarta = FontLoader('PlusJakartaSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    jakarta.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$w.ttf'));
  }
  await jakarta.load();
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  );
  if (root != null && icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
}

DeviceState _running() =>
    (WsEvent.parse(
              File('test/fixtures/ws_state_running.json').readAsStringSync(),
            )
            as StateEvent)
        .state;

DeviceState _withStation(Station Function(Station s) edit) {
  final s = _running();
  return s.copyWith(station: edit(s.station!));
}

final DateTime _receivedAt = DateTime(2026, 10, 28, 14, 30);

/// Gambar upload palsu: salah satu gambar bawaan, dibaca sebagai byte.
const _customVersion = 42;
final Uint8List _customImage = File(
  'assets/backgrounds/kota.jpg',
).readAsBytesSync();

Map<String, DeviceViewState> _scenarios() {
  final unpaired = DeviceState.fromJson(
    (jsonDecode(File('test/fixtures/state_unpaired.json').readAsStringSync())
            as Map<String, dynamic>)['data']
        as Map<String, dynamic>,
  );
  DeviceViewState ready(DeviceState d) => DeviceViewState(
    phase: AppPhase.ready,
    link: LinkStatus.online,
    serverUrl: 'http://192.168.1.20:8080',
    device: d,
    receivedAt: _receivedAt,
  );
  final session = _running().station!.session!;
  return {
    'connecting': const DeviceViewState(
      phase: AppPhase.connecting,
      serverUrl: 'https://apibilling.sissi.id:443',
      setupError: 'Server apibilling.sissi.id tidak terjangkau.',
    ),
    'connecting_lan': const DeviceViewState(
      phase: AppPhase.connecting,
      serverUrl: 'http://192.168.1.20:8080',
      setupError: 'Server 192.168.1.20:8080 tidak terjangkau.',
    ),
    'setup': const DeviceViewState(
      phase: AppPhase.setup,
      serverUrl: 'https://apibilling.sissi.id:443',
    ),
    'pairing': DeviceViewState(
      phase: AppPhase.pairing,
      link: LinkStatus.offline,
      serverUrl: 'http://192.168.1.20:8080',
      device: unpaired,
      receivedAt: _receivedAt,
      model: 'Xiaomi Mi Box S',
    ),
    'idle': ready(
      _withStation(
        (s) => s.copyWith(status: StationStatus.idle, session: null),
      ),
    ),
    'maintenance': ready(
      _withStation(
        (s) => s.copyWith(status: StationStatus.maintenance, session: null),
      ),
    ),
    'playing': ready(_running()),
    'warning': ready(
      _withStation(
        (s) => s.copyWith(session: session.copyWith(remainingSeconds: 240)),
      ),
    ),
    'paused': ready(
      _withStation(
        (s) => s.copyWith(
          status: StationStatus.paused,
          session: session.copyWith(status: StationStatus.paused),
        ),
      ),
    ),
    'open': ready(
      _withStation(
        (s) => s.copyWith(
          session: session.copyWith(
            billingMode: BillingMode.open,
            remainingSeconds: null,
            endsAt: null,
            packageName: '',
            customerName: '',
            rentalAmount: 12000,
            totalAmount: 43000,
          ),
        ),
      ),
    ),
    'idle_bg_retro': ready(
      _withStation(
        (s) => s.copyWith(status: StationStatus.idle, session: null),
      ).copyWith(tvBackground: const TvBackground(id: 'retro')),
    ),
    'playing_bg_senja': ready(
      _running().copyWith(tvBackground: const TvBackground(id: 'senja')),
    ),
    'idle_bg_custom': ready(
      _withStation(
        (s) => s.copyWith(status: StationStatus.idle, session: null),
      ).copyWith(
        tvBackground: const TvBackground(
          id: TvBackground.custom,
          dim: 55,
          imageVersion: _customVersion,
        ),
      ),
    ),
    'timeup': ready(
      _withStation(
        (s) => s.copyWith(
          status: StationStatus.ended,
          session: session.copyWith(
            status: StationStatus.ended,
            remainingSeconds: 0,
          ),
        ),
      ),
    ),
  };
}

Future<GlobalKey> _pumpApp(
  WidgetTester tester,
  DeviceViewState view, {
  double dpr = 1,
  bool overlayPrompted = true,
  bool overlayGranted = false,
  _FakeDevice? device,
}) async {
  SharedPreferences.setMockInitialValues({'overlay_prompted': overlayPrompted});
  final prefs = await SharedPreferences.getInstance();
  tester.view
    ..physicalSize = const Size(1920, 1080)
    ..devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  // Kanal native `sissi/tv`: semua method → false (tidak ada izin overlay,
  // tidak ada input HDMI), kecuali izin overlay bila [overlayGranted].
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    const MethodChannel('sissi/tv'),
    (call) async => call.method == 'canDrawOverlays' && overlayGranted,
  );
  final boundary = GlobalKey();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localStoreProvider.overrideWithValue(LocalStore(prefs)),
        deviceControllerProvider.overrideWith(
          () => device ?? _FakeDevice(view),
        ),
        tickerProvider.overrideWith((ref) => Stream.value(_receivedAt)),
        discoveryServiceProvider.overrideWithValue(_FakeDiscovery()),
        customTvBackgroundProvider(
          _customVersion,
        ).overrideWith((ref) async => _customImage),
      ],
      child: RepaintBoundary(key: boundary, child: const SissiTvApp()),
    ),
  );
  await _settle(tester);
  // Gambar (background) baru ter-decode di luar jam palsu tes.
  await tester.runAsync(() async {
    for (final el in find.byType(Image).evaluate()) {
      await precacheImage((el.widget as Image).image, el);
    }
  });
  await _settle(tester);
  return boundary;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _shot(WidgetTester tester, GlobalKey boundary, String name) async {
  final dir = Platform.environment['SCREENSHOT_DIR'];
  if (dir == null) return;
  await tester.runAsync(() async {
    final ro =
        boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await ro.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
    await _loadFonts();
  });

  for (final dpr in [1.0, 2.0]) {
    for (final entry in _scenarios().entries) {
      testWidgets('${entry.key} @${dpr}x renders without overflow', (
        tester,
      ) async {
        final boundary = await _pumpApp(tester, entry.value, dpr: dpr);
        expect(tester.takeException(), isNull);
        if (dpr == 1.0) await _shot(tester, boundary, entry.key);
        await _unmount(tester);
      });
    }
  }

  testWidgets('D-pad: Mulai Main → Pesan Makanan → add item with OK', (
    tester,
  ) async {
    final boundary = await _pumpApp(tester, _scenarios()['playing']!);
    // Initial focus is "Mulai Main"; move right and activate.
    await _press(tester, LogicalKeyboardKey.arrowRight);
    await _press(tester, LogicalKeyboardKey.select);
    await _settle(tester);
    expect(find.text('Pesan Makanan & Minuman'), findsOneWidget);
    // Focus starts on the first category; step into the product grid.
    await _press(tester, LogicalKeyboardKey.arrowRight);
    await _press(tester, LogicalKeyboardKey.select);
    await _press(tester, LogicalKeyboardKey.gameButtonA);
    await _settle(tester);
    expect(find.text('2x'), findsWidgets);
    expect(tester.takeException(), isNull);
    await _shot(tester, boundary, 'order_menu');
    // Back closes the dialog.
    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('Pesan Makanan & Minuman'), findsNothing);
    await _unmount(tester);
  });

  testWidgets('D-pad: Tambah Waktu dialog lists packages', (tester) async {
    final boundary = await _pumpApp(tester, _scenarios()['playing']!);
    await _press(tester, LogicalKeyboardKey.arrowRight);
    await _press(tester, LogicalKeyboardKey.arrowRight);
    await _press(tester, LogicalKeyboardKey.enter);
    await _settle(tester);
    expect(find.text('Tambah Waktu'), findsWidgets);
    expect(find.text('3 Jam Hemat'), findsWidgets);
    expect(tester.takeException(), isNull);
    await _shot(tester, boundary, 'extend');
    await _unmount(tester);
  });

  testWidgets('first launch asks for overlay permission before connecting', (
    tester,
  ) async {
    final boundary = await _pumpApp(
      tester,
      _scenarios()['connecting']!,
      overlayPrompted: false,
    );
    expect(find.text('Izinkan tampil di atas game'), findsOneWidget);
    expect(find.text('Menghubungkan ke server…'), findsNothing);
    expect(tester.takeException(), isNull);
    await _shot(tester, boundary, 'permission');
    await _press(tester, LogicalKeyboardKey.arrowDown);
    await _press(tester, LogicalKeyboardKey.select); // "Lewati untuk sekarang"
    await _settle(tester);
    expect(find.text('Izinkan tampil di atas game'), findsNothing);
    expect(find.text('Menghubungkan ke server…'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('overlay_prompted'), isTrue);
    await _unmount(tester);
  });

  testWidgets('permission step is skipped when overlay is already allowed', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      _scenarios()['connecting']!,
      overlayPrompted: false,
      overlayGranted: true,
    );
    expect(find.text('Izinkan tampil di atas game'), findsNothing);
    expect(find.text('Menghubungkan ke server…'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('overlay_prompted'), isTrue);
    await _unmount(tester);
  });

  testWidgets('pairing: Ganti Server opens the server picker', (tester) async {
    await _pumpApp(tester, _scenarios()['pairing']!);
    expect(find.text('Ganti Server'), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.select);
    await _settle(tester);
    expect(find.text('Pilih Server'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _unmount(tester);
  });

  testWidgets('connecting: Ganti Server is reachable with the D-pad', (
    tester,
  ) async {
    await _pumpApp(tester, _scenarios()['connecting_lan']!);
    expect(find.textContaining('PC server menyala'), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.arrowRight);
    await _press(tester, LogicalKeyboardKey.select);
    await _settle(tester);
    expect(find.text('Pilih Server'), findsOneWidget);
    await _unmount(tester);
  });

  testWidgets('setup: lists LAN servers and the built-in internet server', (
    tester,
  ) async {
    final view = _scenarios()['setup']!;
    final device = _FakeDevice(view);
    final boundary = await _pumpApp(tester, view, device: device);
    expect(find.text('Server internet (bawaan)'), findsOneWidget);
    expect(find.text('apibilling.sissi.id'), findsOneWidget);
    expect(find.text('Sissi Game Center'), findsOneWidget);
    expect(find.text('192.168.1.31:8080'), findsOneWidget);
    await _shot(tester, boundary, 'setup_servers');
    // Fokus pindah ke server pertama yang ditemukan; OK = pakai server itu.
    await _press(tester, LogicalKeyboardKey.select);
    await _settle(tester);
    expect(device.connectedTo, 'http://192.168.1.20:8080');
    await _unmount(tester);
  });

  testWidgets('setup: D-pad up reaches the internet server', (tester) async {
    final view = _scenarios()['setup']!.copyWith(
      serverUrl: 'http://192.168.1.20:8080',
    );
    final device = _FakeDevice(view);
    await _pumpApp(tester, view, device: device);
    await _press(tester, LogicalKeyboardKey.arrowUp);
    await _press(tester, LogicalKeyboardKey.arrowUp);
    await _press(tester, LogicalKeyboardKey.select);
    await _settle(tester);
    expect(device.connectedTo, 'https://apibilling.sissi.id:443');
    await _unmount(tester);
  });

  testWidgets('setup: remote digits type a manual address', (tester) async {
    await _pumpApp(tester, _scenarios()['setup']!);
    for (final k in [
      LogicalKeyboardKey.digit1,
      LogicalKeyboardKey.digit0,
      LogicalKeyboardKey.period,
      LogicalKeyboardKey.digit5,
    ]) {
      await _press(tester, k);
    }
    expect(find.text('10.5'), findsOneWidget);
    await _unmount(tester);
  });
}
