import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/storage/local_store.dart';
import 'package:sissi_billing_owner/core/theme/app_theme.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

/// Jawaban asli server (data demo), kunci `GET /path`.
final Map<String, dynamic> fixtures =
    jsonDecode(File('test/fixtures/api.json').readAsStringSync())
        as Map<String, dynamic>;

/// Server tiruan: menjawab dari [fixtures] atau [replies], dan mencatat semua
/// permintaan di [calls].
class FakeServer implements HttpClientAdapter {
  FakeServer([this.replies = const {}]);

  /// `POST /stations/x/start` → isi `data`, atau [ApiException] untuk galat.
  final Map<String, Object?> replies;
  final calls = <({String key, Object? body, Map<String, dynamic> query})>[];

  Api get api =>
      Api(Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = this);

  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? _,
    Future<void>? _,
  ) async {
    final key = '${o.method} ${o.path}';
    calls.add((key: key, body: o.data, query: o.queryParameters));
    ResponseBody json(Object? v, int status) => ResponseBody.fromString(
      jsonEncode(v),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
    if (replies.containsKey(key)) {
      final r = replies[key];
      return r is ApiException
          ? json({
              'status': false,
              'message': r.message,
              'error': {'code': r.code},
            }, r.status)
          : json({'status': true, 'message': 'OK', 'data': r}, 200);
    }
    final f = fixtures[key];
    return f != null
        ? json(f, 200)
        : json({'status': false, 'message': 'Tidak ada fixture: $key'}, 404);
  }

  @override
  void close({bool force = false}) {}
}

Future<void> loadFonts() async {
  final loader = FontLoader('PlusJakartaSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    loader.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$w.ttf'));
  }
  await loader.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

/// Simpanan HP palsu yang sudah login sebagai [role].
Future<LocalStore> fakeStore({
  String role = 'owner',
  Map<String, Object> prefs = const {},
}) async {
  final me = (fixtures['GET /auth/me'] as Map)['data'] as Map<String, dynamic>;
  final user = (me['user'] ?? me) as Map<String, dynamic>;
  SharedPreferences.setMockInitialValues({
    'auth': jsonEncode({
      'token': 'tes',
      'user': {...user, 'role': role},
      'tenant': me['tenant'],
    }),
    ...prefs,
  });
  return LocalStore(await SharedPreferences.getInstance());
}

/// Pasang satu halaman (tanpa AppShell) di layar HP 411×914 dengan data
/// fixture, termasuk stasiun real-time. Mengembalikan server tiruannya.
Future<FakeServer> pumpPage(
  WidgetTester tester,
  Widget page, {
  Map<String, Object?> replies = const {},
  String role = 'owner',
  Size size = const Size(411, 914),
}) async {
  await initializeDateFormatting('id_ID');
  await loadFonts();
  // Plugin audio tidak ada di lingkungan tes.
  tester.binding.defaultBinaryMessenger.setMockStreamHandler(
    const EventChannel('xyz.luan/audioplayers.global/events'),
    MockStreamHandler.inline(onListen: (_, _) {}),
  );
  tester.view
    ..devicePixelRatio = 2
    ..physicalSize = size * 2;
  addTearDown(tester.view.reset);
  final server = FakeServer(replies);
  final store = await fakeStore(role: role);
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('shot'),
      child: ProviderScope(
        retry: (_, _) => null,
        overrides: [
          localStoreProvider.overrideWithValue(store),
          apiProvider.overrideWithValue(server.api),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          locale: const Locale('id', 'ID'),
          supportedLocales: const [Locale('id', 'ID')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (_, child) => ToastHost(child: child!),
          // Halaman mengurus keyboard sendiri, seperti di aplikasi.
          home: Scaffold(resizeToAvoidBottomInset: false, body: page),
        ),
      ),
    ),
  );
  final scope = ProviderScope.containerOf(
    tester.element(find.byType(MaterialApp)),
  );
  await tester.runAsync(scope.read(realtimeProvider.notifier).refresh);
  await settle(tester);
  return server;
}

/// Beri waktu data & animasi selesai (pumpAndSettle tak pernah selesai karena
/// ada jam berjalan).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Simpan tangkapan layar ke `$SCREENSHOT_DIR/<name>.png` (dilewati bila env
/// itu kosong).
Future<void> screenshot(WidgetTester tester, String name) async {
  final dir = Platform.environment['SCREENSHOT_DIR'];
  if (dir == null) return;
  await tester.runAsync(() async {
    final b = tester.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('shot')),
    );
    final image = await b.toImage(pixelRatio: 1.5);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Station fixtureStation(bool Function(Station) test) => [
  for (final s in (fixtures['GET /stations'] as Map)['data'] as List)
    Station.fromJson(s as Map<String, dynamic>),
].firstWhere(test);
