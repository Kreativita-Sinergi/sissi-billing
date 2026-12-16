import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/features/devices/devices_page.dart';
import 'package:sissi_billing_owner/features/devices/tv_control.dart';

import 'support/app_harness.dart';

const _narrow = Size(340, 700);

Map<String, dynamic> _device(
  String id,
  String name, {
  String? station,
  bool online = true,
  Map<String, dynamic> extra = const {},
}) => {
  'id': id,
  'kind': 'tv',
  'name': name,
  'pair_code': station == null ? '482913' : null,
  'station_id': station,
  'station_name': station == null ? '' : name,
  'model': 'Xiaomi TV Box S',
  'app_version': '1.2.0+4',
  'ip_address': '192.168.1.24',
  'hdmi_inputs': <Object>[],
  'hdmi_input_id': '',
  'tv_control': {
    'mode': '',
    'token_set': false,
    'commands': <String, Object>{},
  },
  'online': online,
  'last_seen_at': '2026-12-16T10:00:00Z',
  'paired_at': null,
  'created_at': '2026-12-16T09:00:00Z',
  ...extra,
};

final _tv = _device(
  'd1',
  'TV 04',
  station: 's4',
  extra: {
    'hdmi_inputs': [
      {'id': 'hw1', 'label': 'HDMI 1'},
      {'id': 'hw2', 'label': 'HDMI 2 (ARC)'},
    ],
    'hdmi_input_id': 'hw2',
  },
);
final _stb = _device('d2', 'TV 05', station: 's5');
final _pc = _device(
  'd3',
  'PC 01',
  station: 'p1',
  extra: {
    'kind': 'pc',
    'specs': {
      'hostname': 'DESKTOP-7H2K',
      'os': 'Windows 11 Pro 23H2',
      'cpu': 'Intel Core i5-12400F',
      'ram_gb': 15.9,
      'gpu': 'NVIDIA GeForce RTX 3060',
      'mac': '',
    },
  },
);
final _calls = [
  {
    'id': 'c1',
    'station_name': 'TV 04',
    'kind': 'extend',
    'message': 'Tambah waktu: 1 Jam',
    'actionable': true,
    'status': 'open',
    'created_at': '2026-12-16T10:00:00Z',
  },
  {
    'id': 'c2',
    'station_name': 'TV 05',
    'kind': 'help',
    'message': '',
    'status': 'done',
    'handled_by': 'Rina Kasir',
    'created_at': '2026-12-16T09:00:00Z',
  },
];

Map<String, Object?> _replies([Map<String, Object?> more = const {}]) => {
  'GET /devices': [
    _device('x1', '', online: false),
    _device('x2', ''),
    _stb,
    _tv,
    _pc,
  ],
  'GET /calls': _calls,
  ...more,
};

Future<void> _tap(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      f,
      250,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(f.first);
  await tester.pump();
  await tester.tap(f.first);
  await settle(tester);
}

void main() {
  group('kontrol TV', () {
    test('versi aplikasi yang mendukung', () {
      expect(
        ['1.2.0', '1.2.0+3', '1.10.0', '2.0.0'].every(supportsTvControl),
        isTrue,
      );
      expect(['', '1.1.9', '1.0.0', 'dev'].any(supportsTvControl), isFalse);
    });

    test('langkah kosong dibuang, token hanya dikirim bila diubah', () {
      final c = TvControl(
        mode: 'http',
        commands: {
          'ps': [TvStep(url: 'http://a/'), TvStep(url: ' ')],
          'on': [TvStep(url: '')],
        },
      );
      expect(c.payload(null)['commands'], {
        'ps': [
          {'url': 'http://a/'},
        ],
      });
      expect(c.payload(null).containsKey('token'), isFalse);
      expect(c.payload('')['token'], '');
    });

    test('isian yang kurang', () {
      expect(TvControl().problem, isNull);
      expect(TvControl(mode: 'manual').problem, isNull);
      expect(TvControl(mode: 'broadlink').problem, contains('alamat IP'));
      expect(
        TvControl(mode: 'cec', psPort: 1, stbPort: 1).problem,
        contains('berbeda'),
      );
      expect(
        TvControl(
          mode: 'broadlink',
          host: '1.2.3.4',
          commands: {
            'ps': [TvStep(code: 'A')],
            'billing': [TvStep(code: 'B')],
          },
        ).problem,
        isNull,
      );
    });
  });

  testWidgets('pasangkan dari kartu kode', (tester) async {
    final station = fixtureStation((s) => s.name == 'TV 06');
    final server = await pumpPage(
      tester,
      const DevicesPage(),
      replies: _replies({'POST /devices/pair': <String, dynamic>{}}),
    );
    await screenshot(tester, 'devices');
    expect(find.text('Menunggu dipasangkan (2)'), findsOneWidget);
    await tester.tap(find.text('Pasangkan').at(1));
    await settle(tester);
    await _tap(tester, find.text('TV 06'));
    await screenshot(tester, 'pair_sheet');
    await tester.tap(find.text('Pasangkan').last);
    await settle(tester);
    expect(
      server.calls.singleWhere((c) => c.key == 'POST /devices/pair').body,
      {'pair_code': '482913', 'station_id': station.id, 'name': 'TV 06'},
    );
    expect(server.calls.where((c) => c.key == 'GET /devices').length, 2);
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('menu TV, pesan, dan hak kasir', (tester) async {
    final server = await pumpPage(
      tester,
      const DevicesPage(),
      role: 'cashier',
      replies: _replies({'POST /devices/d1/message': null}),
    );
    expect(find.byTooltip('Hapus kode lama'), findsNothing);
    await _tap(tester, find.byTooltip('Menu TV 04'));
    await screenshot(tester, 'device_menu');
    expect(find.text('Hapus perangkat'), findsNothing);
    await _tap(tester, find.text('Kirim pesan'));
    await _tap(tester, find.text('Silakan ke kasir'));
    await _tap(tester, find.text('Kirim'));
    expect(
      server.calls.singleWhere((c) => c.key.endsWith('/message')).body,
      {'text': 'Silakan ke kasir'},
    );
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('matikan PC perlu konfirmasi', (tester) async {
    final server = await pumpPage(
      tester,
      const DevicesPage(),
      replies: _replies({'POST /devices/d3/command': null}),
      size: _narrow,
    );
    await _tap(tester, find.text('PC'));
    await _tap(tester, find.text('Matikan'));
    await screenshot(tester, 'pc_shutdown_340');
    expect(server.calls.any((c) => c.key.endsWith('/command')), isFalse);
    await tester.tap(find.text('Matikan').last);
    await settle(tester);
    expect(
      server.calls.singleWhere((c) => c.key.endsWith('/command')).body,
      {'command': 'shutdown'},
    );
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('rekam remote lewat alat IR lalu simpan', (tester) async {
    final server = await pumpPage(
      tester,
      const DevicesPage(),
      replies: _replies({
        'POST /devices/d2/tv-control': {
          'ok': true,
          'code': 'JgBQ',
          'devices': [
            {'host': '192.168.1.60', 'name': 'RM4 mini'},
          ],
        },
        'PUT /devices/d2': <String, dynamic>{},
      }),
      size: _narrow,
    );
    await _tap(tester, find.byTooltip('Menu TV 05'));
    await _tap(tester, find.text('Atur input & kontrol TV'));
    await screenshot(tester, 'tv_control_340');
    await _tap(tester, find.text('Alat IR Broadlink'));
    await _tap(tester, find.text('Cari alat'));
    await _tap(tester, find.text('Rekam'));
    await _tap(tester, find.text('Rekam'));
    await screenshot(tester, 'tv_control_ir_340');
    final learn = server.calls.where((c) => c.key.endsWith('/tv-control'));
    expect(learn.map((c) => (c.body! as Map)['action']), [
      'discover',
      'learn',
      'learn',
    ]);
    await _tap(tester, find.text('Simpan'));
    expect(server.calls.singleWhere((c) => c.key == 'PUT /devices/d2').body, {
      'name': 'TV 05',
      'hdmi_input_id': '',
      'tv_control': {
        'mode': 'broadlink',
        'host': '192.168.1.60',
        'ps_port': 0,
        'stb_port': 0,
        'power_toggle': false,
        'wake_delay_sec': 8,
        'commands': {
          'ps': [
            {'code': 'JgBQ', 'delay_ms': 800},
          ],
          'billing': [
            {'code': 'JgBQ', 'delay_ms': 800},
          ],
        },
      },
    });
    await tester.pump(const Duration(seconds: 7));
  });

  testWidgets('mode HTTP & CEC tidak meluap di layar sempit', (tester) async {
    await pumpPage(
      tester,
      const DevicesPage(),
      replies: _replies(),
      size: _narrow,
    );
    await _tap(tester, find.byTooltip('Menu TV 04'));
    await _tap(tester, find.text('Atur input & kontrol TV'));
    await _tap(tester, find.text('HDMI 1'));
    await screenshot(tester, 'tv_inputs_340');
    await _tap(tester, find.text('Perintah HTTP'));
    await _tap(tester, find.text('Isi perintah'));
    await _tap(tester, find.text('Tambah langkah'));
    await screenshot(tester, 'tv_http_340');
    await _tap(tester, find.text('HDMI-CEC dari STB'));
    expect(
      find.text('Pilih port HDMI PlayStation dan STB yang berbeda.'),
      findsOneWidget,
    );
    await screenshot(tester, 'tv_cec_340');
  });

  testWidgets('setujui panggilan dari riwayat', (tester) async {
    final server = await pumpPage(
      tester,
      const DevicesPage(),
      replies: _replies({'POST /calls/c1/approve': null}),
      size: _narrow,
    );
    await tester.scrollUntilVisible(
      find.text('Setujui'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    await screenshot(tester, 'calls_340');
    await _tap(tester, find.text('Setujui'));
    expect(
      server.calls.where((c) => c.key == 'POST /calls/c1/approve').length,
      1,
    );
    await tester.pump(const Duration(seconds: 7));
  });
}
