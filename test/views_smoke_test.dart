import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sissi_billing_pc/app/app.dart';
import 'package:sissi_billing_pc/core/storage/local_store.dart';
import 'package:sissi_billing_pc/core/theme/app_theme.dart';
import 'package:sissi_billing_pc/features/device/controllers/pc_controller.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';
import 'package:sissi_billing_pc/features/device/models/pc_view_state.dart';
import 'package:sissi_billing_pc/features/ui/controllers/ui_state.dart';

final now = DateTime.now();

DeviceState device({Session? session, String status = StationStatus.idle}) =>
    DeviceState(
      paired: true,
      deviceName: 'PC-WARNET-07',
      businessName: 'Sissi Game Center Cabang Panjang Sekali',
      idleMessage: 'Selamat datang! Silakan ke kasir untuk mulai bermain.',
      station: Station(
        name: 'PC-07',
        consoleType: 'pc',
        pricePerHour: 5000,
        basePricePerHour: 7000,
        activeRateName: 'Happy hour',
        status: session?.status ?? status,
        session: session,
        nextBooking: BookingBrief(
          customerName: 'Budi',
          startAt: now.add(const Duration(hours: 2)),
          endAt: now.add(const Duration(hours: 4)),
        ),
      ),
      packages: [
        for (var i = 1; i <= 7; i++)
          RentalPackage(
            id: 'p$i',
            name: '$i Jam',
            durationMinutes: 60 * i,
            price: 5000 * i,
          ),
      ],
      products: const [
        Product(
          id: 'a',
          name: 'Indomie Goreng Telur',
          category: 'Makanan',
          price: 12000,
          stock: 5,
        ),
        Product(
          id: 'b',
          name: 'Es Teh Manis',
          category: 'Minuman',
          price: 5000,
        ),
        Product(
          id: 'c',
          name: 'Kopi Susu',
          category: 'Minuman',
          price: 8000,
          stock: 0,
        ),
      ],
      serverTime: now,
    );

Session session({
  String mode = BillingMode.package,
  String status = StationStatus.running,
}) => Session(
  id: 's1',
  billingMode: mode,
  status: status,
  packageName: '2 Jam',
  bookedMinutes: 120,
  remainingSeconds: mode == BillingMode.package ? 200 : null,
  pricePerHour: 5000,
  playedSeconds: 3600,
  rentalAmount: 10000,
  fnbAmount: 17000,
  totalAmount: 27000,
  orders: const [
    SessionOrder(productName: 'Indomie Goreng Telur', qty: 1, subtotal: 12000),
  ],
  startedAt: now.subtract(const Duration(hours: 1)),
  serverTime: now,
);

Future<ProviderContainer> pump(
  WidgetTester tester,
  Size size,
  DeviceState? state, {
  bool panel = false,
  bool admin = false,
}) async {
  await initializeDateFormatting('id_ID');
  SharedPreferences.setMockInitialValues({});
  final store = LocalStore(await SharedPreferences.getInstance());
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      localStoreProvider.overrideWithValue(store),
      tickerProvider.overrideWith((ref) => Stream.value(now)),
    ],
  );
  addTearDown(container.dispose);
  if (state != null) container.read(pcControllerProvider.notifier).apply(state);
  container.read(panelOpenProvider.notifier).set(open: panel);
  container.read(adminOpenProvider.notifier).set(open: admin);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.dark(), home: const PcRoot()),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  return container;
}

void main() {
  for (final size in const [
    Size(1920, 1080),
    Size(1366, 768),
    Size(2560, 1080),
  ]) {
    testWidgets('layar kunci kosong ${size.width}×${size.height}', (t) async {
      await pump(t, size, device());
      expect(find.text('PC-07'), findsOneWidget);
      expect(find.text('PC siap dipakai'), findsOneWidget);
    });
  }

  testWidgets('layar pairing', (t) async {
    await pump(
      t,
      const Size(1366, 768),
      DeviceState(serverTime: now, pairCode: '482913'),
    );
    expect(find.text('Pasangkan PC ini'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
  });

  testWidgets('waktu habis menampilkan tagihan', (t) async {
    await pump(
      t,
      const Size(1366, 768),
      device(session: session(status: StationStatus.ended)),
    );
    expect(find.text('Waktu habis'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
  });

  testWidgets('timer mini paket', (t) async {
    await pump(t, const Size(340, 96), device(session: session()));
    expect(find.textContaining('Sisa waktu'), findsOneWidget);
  });

  testWidgets('timer mini argo: offline menghitung mundur kunci', (t) async {
    await pump(
      t,
      const Size(340, 96),
      device(session: session(mode: BillingMode.open)),
    );
    // Hitung mundur memakai jam sungguhan: di mesin lambat (CI) bisa sudah
    // lewat beberapa detik sejak `now` diambil.
    expect(
      find.textContaining(RegExp(r'Offline · kunci (10:00|09:[45]\d)')),
      findsOneWidget,
    );
  });

  testWidgets('timer mini argo online + pesan', (t) async {
    final c = await pump(
      t,
      const Size(340, 216),
      device(session: session(mode: BillingMode.open)),
    );
    final pc = c.read(pcControllerProvider.notifier);
    pc
      ..view = pc.view.copyWith(link: LinkStatus.online)
      ..notice(
        'Pesan dari kasir yang cukup panjang untuk dua baris',
        body: 'dari Kasir 1',
      );
    await t.pump(const Duration(seconds: 1));
    expect(find.textContaining('Durasi main'), findsOneWidget);
    expect(find.textContaining('Pesan dari kasir'), findsOneWidget);
    // Selesaikan timer awal flutter_animate.
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('panel: tambah waktu, pesan makanan, kasir', (t) async {
    await pump(
      t,
      const Size(420, 660),
      device(session: session()),
      panel: true,
    );
    expect(find.text('Minta'), findsWidgets);
    await t.tap(find.text('Pesan makanan'));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.add_rounded).first);
    await t.pump();
    expect(find.text('Kirim pesanan'), findsOneWidget);
    await t.tap(find.text('Kasir'));
    await t.pumpAndSettle();
    expect(find.text('SUDAH MASUK TAGIHAN'), findsOneWidget);
  });

  testWidgets('admin: PIN salah lalu benar', (t) async {
    await pump(t, const Size(1366, 768), device(), admin: true);
    await t.enterText(find.byType(TextField), '0000');
    await t.tap(find.text('Masuk'));
    await t.pump();
    expect(find.text('PIN salah.'), findsOneWidget);
    await t.enterText(find.byType(TextField), '2580');
    await t.tap(find.text('Masuk'));
    await t.pump();
    expect(find.text('Pengaturan PC'), findsOneWidget);
  });
}
