import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';

/// Keyboard terbuka di tablet: kolom yang diketik harus tetap terlihat di
/// atas keyboard, tidak terdorong keluar dialog.
void main() {
  for (final (name, size, keyboard) in const [
    ('tablet mendatar', Size(1280, 800), 360.0),
    ('tablet tegak', Size(800, 1280), 400.0),
    ('HP', Size(390, 844), 300.0),
  ]) {
    testWidgets('kolom tetap terlihat saat keyboard terbuka ($name)', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (c) => TextButton(
                onPressed: () => showSheet<void>(
                  c,
                  (_) => AppSheet(
                    title: 'Produk baru',
                    subtitle: 'Isi nama dan harga',
                    icon: Icons.add,
                    actions: [
                      FilledButton(
                        onPressed: () {},
                        child: const Text('Simpan'),
                      ),
                    ],
                    child: const Column(
                      children: [
                        TextField(key: Key('nama')),
                        SizedBox(height: 12),
                        TextField(key: Key('harga')),
                      ],
                    ),
                  ),
                ),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('buka'));
      await t.pumpAndSettle();

      t.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await t.pumpAndSettle();

      final visible = size.height - keyboard;
      for (final k in ['nama', 'harga']) {
        final r = t.getRect(find.byKey(Key(k)));
        expect(r.height, greaterThan(30), reason: '$k terjepit');
        expect(
          r.bottom,
          lessThanOrEqualTo(visible),
          reason: '$k tertutup keyboard',
        );
        expect(r.top, greaterThanOrEqualTo(0), reason: '$k terdorong ke atas');
      }
      // Kolom yang terpotong dialog tetap punya Rect; pastikan bisa disentuh.
      expect(find.byKey(const Key('nama')).hitTestable(), findsOneWidget);
      final save = t.getRect(find.text('Simpan'));
      expect(
        save.bottom,
        lessThanOrEqualTo(visible),
        reason: 'tombol tertutup keyboard',
      );
      expect(t.takeException(), isNull);
    });
  }
}
