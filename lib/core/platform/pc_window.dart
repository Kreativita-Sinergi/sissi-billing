import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:sissi_billing_pc/core/config/app_config.dart';
import 'package:sissi_billing_pc/core/theme/app_colors.dart';
import 'package:window_manager/window_manager.dart';

/// Bentuk jendela aplikasi.
enum WindowMode {
  /// Layar kunci: penuh, selalu di atas, menutupi desktop.
  lock(null),

  /// Timer kecil di pojok kanan atas selama sesi berjalan.
  mini(Size(340, 96)),

  /// Timer kecil + pesan (peringatan, pesan kasir).
  miniNotice(Size(340, 216)),

  /// Panel lengkap: tagihan, tambah waktu, pesan makanan, panggil kasir.
  panel(Size(420, 660));

  const WindowMode(this.size);
  final Size? size;
}

/// Mengatur jendela desktop lewat `window_manager`. Semua perubahan diantre
/// berurutan supaya transisi cepat (kunci → buka → kunci) tidak saling tindih.
abstract final class PcWindow {
  static const _margin = 16.0;
  static WindowMode? _current;
  static Future<void> _queue = Future.value();

  static bool get supported =>
      !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);

  static Future<void> init() async {
    if (!supported) return;
    await windowManager.ensureInitialized();
    const options = WindowOptions(
      title: 'Sissi Billing PC',
      size: Size(1280, 800),
      center: true,
      backgroundColor: AppColors.bg,
      titleBarStyle: TitleBarStyle.hidden,
      skipTaskbar: AppConfig.kiosk,
      alwaysOnTop: AppConfig.kiosk,
      fullScreen: AppConfig.kiosk,
    );
    await windowManager.waitUntilReadyToShow(options, () async {
      // Alt+F4 / tombol tutup tidak menutup aplikasi; keluar hanya lewat admin.
      await windowManager.setPreventClose(AppConfig.kiosk);
      await windowManager.show();
      await windowManager.focus();
    });
  }

  static Future<void> apply(WindowMode mode) {
    return _queue = _queue.then((_) => _apply(mode)).catchError((Object _) {});
  }

  static Future<void> _apply(WindowMode mode) async {
    if (!supported || mode == _current) return;
    final previous = _current;
    _current = mode;
    final wm = windowManager;

    if (mode == WindowMode.lock) {
      if (AppConfig.kiosk) {
        await wm.setAlwaysOnTop(true);
        await wm.setSkipTaskbar(true);
        await wm.setFullScreen(true);
      } else {
        await wm.setSize(const Size(1280, 800));
        await wm.center();
      }
      await wm.show();
      await wm.focus();
      return;
    }

    final size = mode.size!;
    // Pertahankan sudut kanan atas bila pelanggan sudah menggeser timer.
    Offset? anchor;
    if (previous != null && previous != WindowMode.lock) {
      final b = await wm.getBounds();
      anchor = Offset(b.right - size.width, b.top);
    }
    if (previous == null || previous == WindowMode.lock) {
      if (await wm.isFullScreen()) await wm.setFullScreen(false);
    }
    await wm.setAlwaysOnTop(true);
    await wm.setSkipTaskbar(true);
    await wm.setSize(size);
    if (anchor != null) {
      await wm.setPosition(anchor);
    } else {
      await wm.setAlignment(Alignment.topRight);
      final p = await wm.getPosition();
      await wm.setPosition(Offset(p.dx - _margin, p.dy + _margin));
    }
    await wm.show();
    if (mode == WindowMode.panel) await wm.focus();
  }

  /// Saat layar kunci kehilangan fokus (mis. jendela lain muncul), ambil lagi.
  static Future<void> refocusLock() async {
    if (!supported || !AppConfig.kiosk || _current != WindowMode.lock) return;
    await windowManager.show();
    await windowManager.focus();
  }

  /// Keluar sungguhan (menu admin).
  static Future<void> quit() async {
    if (!supported) exit(0);
    await windowManager.setPreventClose(false);
    await windowManager.destroy();
  }
}
