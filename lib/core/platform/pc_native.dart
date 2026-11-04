import 'dart:io';

import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_pc/features/device/models/device_api_models.dart';

part 'pc_native.g.dart';

/// Jembatan ke Windows: kunci keyboard (Alt+Tab, Win, Ctrl+Esc, Alt+F4),
/// perintah sistem (restart/matikan/logoff), dan spesifikasi PC.
///
/// Hook keyboard ada di runner C++ (`windows/runner/kiosk.cpp`), lewat
/// MethodChannel `sissi/pc`. Di platform lain semuanya no-op supaya aplikasi
/// tetap bisa dijalankan & dites di macOS/Linux.
class PcNative {
  static const _channel = MethodChannel('sissi/pc');

  bool get _isWindows => Platform.isWindows;

  /// Blokir tombol yang bisa dipakai keluar dari layar kunci.
  Future<void> setKeyboardLock({required bool locked}) async {
    if (!_isWindows) return;
    try {
      await _channel.invokeMethod<void>('setKeyboardLock', locked);
    } on PlatformException {
      // Runner lama tanpa hook: layar kunci tetap fullscreen & always-on-top.
    }
  }

  /// Daftarkan aplikasi ke `HKCU\...\Run` supaya menyala tiap Windows login.
  /// Dipanggil setiap start (murah) sehingga pindah folder pun ikut terbarui.
  Future<void> ensureAutoStart() async {
    if (!_isWindows) return;
    try {
      await Process.run('reg', [
        'add',
        r'HKCU\Software\Microsoft\Windows\CurrentVersion\Run',
        '/v',
        'SissiBillingPC',
        '/t',
        'REG_SZ',
        '/d',
        '"${Platform.resolvedExecutable}"',
        '/f',
      ]);
    } on Object {
      // Tanpa izin registry: pemilik bisa menaruh shortcut di folder Startup.
    }
  }

  /// Jalankan perintah sistem. Tidak pernah dipanggil di luar Windows.
  Future<void> system(String command) async {
    if (!_isWindows) return;
    final args = switch (command) {
      'restart' => [
        '/r',
        '/t',
        '5',
        '/c',
        'Sissi Billing: PC dinyalakan ulang oleh kasir',
      ],
      'shutdown' => [
        '/s',
        '/t',
        '5',
        '/c',
        'Sissi Billing: PC dimatikan oleh kasir',
      ],
      'logoff' => ['/l'],
      _ => const <String>[],
    };
    if (args.isEmpty) return;
    await Process.run('shutdown', args);
  }

  /// Spesifikasi PC untuk kartu perangkat di kasir.
  Future<PcSpecs> specs() async {
    final hostname = Platform.localHostname;
    if (!_isWindows) {
      return PcSpecs(hostname: hostname, os: Platform.operatingSystemVersion);
    }
    String ps(String expr) {
      try {
        final r = Process.runSync('powershell', [
          '-NoProfile',
          '-Command',
          expr,
        ]);
        return (r.stdout as String).trim();
      } on Object {
        return '';
      }
    }

    final ram = double.tryParse(
      ps(
        '[math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 1)',
      ).replaceAll(',', '.'),
    );
    return PcSpecs(
      hostname: hostname,
      os: ps('(Get-CimInstance Win32_OperatingSystem).Caption'),
      cpu: ps(
        '(Get-CimInstance Win32_Processor | Select-Object -First 1).Name',
      ),
      ramGb: ram ?? 0,
      gpu: ps(
        '(Get-CimInstance Win32_VideoController | Select-Object -First 1).Name',
      ),
      mac: ps(
        "(Get-NetAdapter -Physical | Where-Object Status -eq 'Up' | Select-Object -First 1).MacAddress",
      ).replaceAll('-', ':'),
    );
  }
}

@Riverpod(keepAlive: true)
PcNative pcNative(Ref ref) => PcNative();
