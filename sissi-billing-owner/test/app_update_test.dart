import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sissi_billing_owner/core/update/app_update.dart';

class _FakeBackend extends UpdateBackend {
  _FakeBackend({
    this.latest,
    this.installed = 2,
    this.installResult = 'started',
  });
  UpdateInfo? latest;
  int installed;
  String installResult;
  final installs = <String>[];

  @override
  bool get supported => true;
  @override
  Future<int> installedVersionCode() async => installed;
  @override
  Future<UpdateInfo?> fetchLatest() async => latest;
  @override
  Future<String> download(
    UpdateInfo info,
    void Function(double) onProgress,
    CancelToken cancel,
  ) async {
    onProgress(.5);
    return '/cache/updates/a.apk';
  }

  @override
  Future<String> install(String path) async {
    installs.add(path);
    return installResult;
  }
}

const _v3 = UpdateInfo(
  versionCode: 3,
  versionName: '1.0.2',
  url: 'https://x/a.apk',
);

void main() {
  test('UpdateInfo.tryParse menolak isi yang tidak lengkap', () {
    expect(UpdateInfo.tryParse({'versionCode': 3}), isNull);
    expect(UpdateInfo.tryParse('x'), isNull);
    final info = UpdateInfo.tryParse({
      'versionCode': 3,
      'versionName': '1.0.2',
      'url': 'https://x/a.apk',
      'size': 10,
      'force': true,
    })!;
    expect(info.isNewerThan(2), isTrue);
    expect(info.isNewerThan(3), isFalse);
    expect(info.force, isTrue);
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

  test('versi baru → unduh lalu buka pemasang', () async {
    final b = _FakeBackend(latest: _v3);
    final c = make(b);
    final ctrl = c.read(updateProvider.notifier);
    expect(await ctrl.check(), CheckResult.available);
    expect(c.read(updateProvider).prompt, isTrue);
    await ctrl.download();
    expect(c.read(updateProvider).phase, UpdatePhase.ready);
    expect(b.installs, ['/cache/updates/a.apk']);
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

  test('pembaruan wajib tidak bisa ditunda', () async {
    final c = make(
      _FakeBackend(
        latest: const UpdateInfo(
          versionCode: 3,
          versionName: '1.0.2',
          url: 'https://x/a.apk',
          force: true,
        ),
      ),
    );
    final ctrl = c.read(updateProvider.notifier);
    await ctrl.check();
    ctrl.later();
    expect(c.read(updateProvider).prompt, isTrue);
  });
}
