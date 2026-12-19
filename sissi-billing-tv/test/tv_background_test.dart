import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/station/controllers/tv_background_controller.dart';

void main() {
  group('TvBackground', () {
    test('parses from device state and defaults when missing', () {
      final now = DateTime(2026, 12, 18).toIso8601String();
      final old = DeviceState.fromJson({'server_time': now});
      expect(old.tvBackground, const TvBackground());
      expect(old.tvBackground.presetAsset, isNull);
      expect(old.tvBackground.isCustom, isFalse);

      final custom = DeviceState.fromJson({
        'server_time': now,
        'tv_background': {'id': 'custom', 'dim': 50, 'image_version': 1234},
      }).tvBackground;
      expect(custom.isCustom, isTrue);
      expect(custom.dim, 50);
      expect(custom.imageVersion, 1234);
    });

    test('every preset has its asset; unknown ids fall back', () {
      for (final id in TvBackground.presets) {
        final asset = TvBackground(id: id).presetAsset!;
        expect(File(asset).existsSync(), isTrue, reason: asset);
      }
      expect(const TvBackground(id: 'dari-server-baru').presetAsset, isNull);
      // "custom" tanpa versi gambar = animasi bawaan.
      expect(const TvBackground(id: TvBackground.custom).isCustom, isFalse);
    });
  });

  group('TvBackgroundCache', () {
    late Directory dir;
    late TvBackgroundCache cache;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('tvbg');
      cache = TvBackgroundCache(() async => dir);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('keeps only the newest version and serves it offline', () async {
      expect(await cache.read(1), isNull);
      expect(await cache.latest(), isNull);

      await cache.write(1, Uint8List.fromList([1, 1]));
      await cache.write(2, Uint8List.fromList([2, 2, 2]));
      expect(await cache.read(1), isNull);
      expect(await cache.read(2), [2, 2, 2]);
      // Server belum terjangkau untuk versi 3: pakai yang terakhir tersimpan.
      expect(await cache.read(3), isNull);
      expect(await cache.latest(), [2, 2, 2]);
      // Berkas lain di folder yang sama tidak disentuh.
      File('${dir.path}/lain.txt').writeAsStringSync('x');
      await cache.write(3, Uint8List.fromList([3]));
      expect(File('${dir.path}/lain.txt').existsSync(), isTrue);
      expect(dir.listSync().length, 2);
    });
  });
}
