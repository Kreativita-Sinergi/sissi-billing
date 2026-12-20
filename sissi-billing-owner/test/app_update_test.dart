import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/update/app_update.dart';

class _FakeBackend extends UpdateBackend {
  _FakeBackend({
    this.latest,
    this.installed = 2,
    this.installResult = 'started',
    this.corrupt = false,
  });
  UpdateInfo? latest;
  int installed;
  String installResult;
  bool corrupt;
  Completer<void>? hold;
  final installs = <String>[];

  @override
  bool get supported => true;
  @override
  Future<InstalledVersion> installedVersion() async =>
      (code: installed, name: '1.0.$installed');
  @override
  Future<UpdateInfo?> fetchLatest() async => latest;
  @override
  Future<String> download(
    UpdateInfo info,
    void Function(int, int) onProgress,
    CancelToken cancel,
  ) async {
    onProgress(5, 10);
    await hold?.future;
    return '/cache/updates/a.apk';
  }

  @override
  Future<void> verify(UpdateInfo info, String path) async {
    if (corrupt) throw const UpdateCorrupt();
  }

  @override
  Future<String> install(String path) async {
    installs.add(path);
    return installResult;
  }
}

const _v3 = UpdateInfo(
  versionCode: 3,
  versionName: '1.0.3',
  url: 'https://x/a.apk',
);

const _v3Force = UpdateInfo(
  versionCode: 3,
  versionName: '1.0.3',
  url: 'https://x/a.apk',
  force: true,
);

void main() {
  test('UpdateInfo.tryParse menolak isi yang tidak lengkap', () {
    expect(UpdateInfo.tryParse({'versionCode': 3}), isNull);
    expect(UpdateInfo.tryParse('x'), isNull);
    final info = UpdateInfo.tryParse({
      'versionCode': 3,
      'versionName': '1.0.3',
      'url': 'https://x/a.apk',
      'size': 10,
      'sha256': 'ABC',
      'notes': '- Cetak struk lebih cepat\n\n• Laporan baru \n',
      'force': true,
    })!;
    expect(info.isNewerThan(2), isTrue);
    expect(info.isNewerThan(3), isFalse);
    expect(info.force, isTrue);
    expect(info.sha256, 'abc');
    expect(info.noteList, ['Cetak struk lebih cepat', 'Laporan baru']);
  });

  test('formatMb memakai koma', () {
    expect(formatMb(6710886), '6,4 MB');
  });

  group('verify', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('upd'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('cocok → lolos; sidik beda → berkas dihapus', () async {
      final f = File('${dir.path}/a.apk')..writeAsBytesSync(utf8.encode('apk'));
      final sum = sha256.convert(utf8.encode('apk')).toString();
      final b = UpdateBackend();
      await b.verify(
        UpdateInfo(
          versionCode: 3,
          versionName: '',
          url: 'u',
          size: 3,
          sha256: sum,
        ),
        f.path,
      );
      await expectLater(
        b.verify(
          const UpdateInfo(
            versionCode: 3,
            versionName: '',
            url: 'u',
            sha256: 'beda',
          ),
          f.path,
        ),
        throwsA(isA<UpdateCorrupt>()),
      );
      expect(f.existsSync(), isFalse);
    });

    test('ukuran beda → rusak', () async {
      final f = File('${dir.path}/a.apk')..writeAsBytesSync([1, 2]);
      await expectLater(
        UpdateBackend().verify(
          const UpdateInfo(versionCode: 3, versionName: '', url: 'u', size: 3),
          f.path,
        ),
        throwsA(isA<UpdateCorrupt>()),
      );
    });
  });

  ProviderContainer make(_FakeBackend b) {
    final c = ProviderContainer(
      overrides: [updateBackendProvider.overrideWithValue(b)],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('versi sama → tidak ada dialog', () async {
    final c = make(_FakeBackend(latest: _v3, installed: 3));
    expect(
      await c.read(updateProvider.notifier).check(),
      CheckResult.upToDate,
    );
    expect(c.read(updateProvider).prompt, isFalse);
  });

  test('versi baru → unduh, periksa, lalu buka pemasang', () async {
    final b = _FakeBackend(latest: _v3)..hold = Completer();
    final c = make(b);
    final ctrl = c.read(updateProvider.notifier);
    expect(await ctrl.check(), CheckResult.available);
    expect(c.read(updateProvider).prompt, isTrue);
    expect(c.read(updateProvider).installedName, '1.0.2');
    final done = ctrl.download();
    await Future<void>.delayed(Duration.zero);
    expect(c.read(updateProvider).received, 5);
    expect(c.read(updateProvider).total, 10);
    b.hold!.complete();
    await done;
    expect(c.read(updateProvider).phase, UpdatePhase.ready);
    expect(c.read(updateProvider).installing, isTrue);
    expect(b.installs, ['/cache/updates/a.apk']);
    // Layar pemasangan dibatalkan → tombol "Pasang sekarang" kembali.
    await ctrl.resumed();
    expect(c.read(updateProvider).installing, isFalse);
  });

  test('berkas rusak → gagal, tidak dipasang', () async {
    final b = _FakeBackend(latest: _v3, corrupt: true);
    final c = make(b);
    final ctrl = c.read(updateProvider.notifier);
    await ctrl.check();
    await ctrl.download();
    expect(c.read(updateProvider).phase, UpdatePhase.failed);
    expect(c.read(updateProvider).failure, UpdateFailure.corrupt);
    expect(b.installs, isEmpty);
  });

  test('izin belum ada → pasang lagi saat kembali dari Setelan', () async {
    final b = _FakeBackend(latest: _v3, installResult: 'permission');
    final c = make(b);
    final ctrl = c.read(updateProvider.notifier);
    await ctrl.check();
    await ctrl.download();
    expect(c.read(updateProvider).phase, UpdatePhase.needsPermission);
    b.installResult = 'started';
    await ctrl.resumed();
    expect(c.read(updateProvider).phase, UpdatePhase.ready);
    expect(b.installs, hasLength(2));
  });

  test('"Nanti" bertahan saat cek otomatis, tidak saat cek manual', () async {
    final c = make(_FakeBackend(latest: _v3));
    final ctrl = c.read(updateProvider.notifier);
    await ctrl.check();
    ctrl.later();
    expect(c.read(updateProvider).prompt, isFalse);
    await ctrl.check();
    expect(c.read(updateProvider).prompt, isFalse);
    await ctrl.check(manual: true);
    expect(c.read(updateProvider).prompt, isTrue);
  });

  test(
    'pembaruan wajib tidak bisa ditunda, tapi unduhannya bisa dibatalkan',
    () async {
      final b = _FakeBackend(latest: _v3Force)..hold = Completer();
      final c = make(b);
      final ctrl = c.read(updateProvider.notifier);
      await ctrl.check();
      ctrl.later();
      expect(c.read(updateProvider).prompt, isTrue);
      unawaited(ctrl.download());
      await Future<void>.delayed(Duration.zero);
      ctrl.cancel();
      expect(c.read(updateProvider).phase, UpdatePhase.available);
      expect(c.read(updateProvider).prompt, isTrue);
      b.hold!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(b.installs, isEmpty);
    },
  );
}
