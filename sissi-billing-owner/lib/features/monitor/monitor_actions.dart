import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:sissi_billing_owner/core/data/providers.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/network/api.dart';
import 'package:sissi_billing_owner/core/realtime/realtime.dart';
import 'package:sissi_billing_owner/core/utils/fmt.dart';
import 'package:sissi_billing_owner/features/payment/payment_sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/sheet.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

/// Rincian sesi (dengan linimasa); dimuat ulang tiap potret sesi baru.
final FutureProviderFamily<PlaySession, String> sessionDetailProvider =
    FutureProvider.autoDispose.family<PlaySession, String>((ref, id) {
      ref.watch(
        realtimeProvider.select(
          (s) => s.stations.values
              .where((x) => x.session?.id == id)
              .firstOrNull
              ?.session
              ?.serverTime,
        ),
      );
      return ref.watch(apiProvider).get('/sessions/$id', PlaySession.fromJson);
    });

/// State = id stasiun yang sedang menunggu jawaban server (cegah klik ganda).
final monitorActionsProvider = NotifierProvider<MonitorActions, Set<String>>(
  MonitorActions.new,
);

const _pcCommands = {
  'lock': (title: 'Kunci', message: '', ok: 'PC dikunci'),
  'restart': (
    title: 'Restart',
    message: 'Pekerjaan yang belum disimpan di PC akan hilang.',
    ok: 'PC sedang dinyalakan ulang',
  ),
  'shutdown': (
    title: 'Matikan',
    message: 'PC dimatikan. Nyalakan lagi dengan tombol power.',
    ok: 'PC sedang dimatikan',
  ),
};

/// Semua aksi sesi dari Monitor. Hasilnya langsung diterapkan ke stasiun
/// real-time tanpa menunggu WebSocket, lalu diumumkan lewat toast.
class MonitorActions extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  Api get _api => ref.read(apiProvider);
  Realtime get _rt => ref.read(realtimeProvider.notifier);

  Future<bool> _run(
    Station s,
    String path,
    Object? body,
    String title, [
    String? message,
  ]) async {
    if (state.contains(s.id)) return false;
    state = {...state, s.id};
    try {
      final data = await _api.post(path, body);
      if (!ref.mounted) return false;
      final updated = Station.fromJson((data as Map).cast());
      _rt.apply(updated);
      Toast.success(title, message);
      if (s.session != null) {
        ref.invalidate(sessionDetailProvider(s.session!.id));
      }
      // Saldo waktu member bisa berubah (dipakai / dikembalikan).
      if ((updated.session?.memberId ?? s.session?.memberId) != null) {
        ref.invalidate(membersProvider);
      }
      return true;
    } on Object catch (e) {
      Toast.error('Gagal', errorMessage(e));
      return false;
    } finally {
      if (ref.mounted) state = {...state}..remove(s.id);
    }
  }

  /// Perintah singkat tanpa perubahan stasiun.
  Future<bool> _send(
    String path,
    Object? body,
    String ok, {
    String? message,
    String failed = 'Gagal',
  }) async {
    try {
      await _api.post(path, body);
      Toast.success(ok, message);
      return true;
    } on ApiException catch (e) {
      Toast.error(failed, e.message);
      return false;
    }
  }

  String _session(Station s, String action) =>
      '/sessions/${s.session?.id}/$action';

  static Map<String, Object?> _payBody(PayInput i) => {
    'payment_method': i.method,
    'paid': i.paid,
    'discount': i.discount,
    'note': '',
    'member_id': ?i.memberId,
    if (i.redeemPoints > 0) 'redeem_points': i.redeemPoints,
  };

  static Map<String, Object?> _extendBody(
    String? packageId,
    int? minutes, {
    bool memberTime = false,
  }) => memberTime
      ? {'use_member_time': true, 'minutes': 0}
      : packageId != null
      ? {'package_id': packageId}
      : {'minutes': minutes};

  /// Aksi yang sekaligus menerima pembayaran (dari lembar bayar): galat
  /// dilempar supaya tampil di lembar bayar, transaksinya untuk struk.
  Future<Transaction> _paid(Station s, String path, Object body) async {
    final data = await _api.post(path, body);
    final updated = Station.fromJson((data as Map).cast());
    if (ref.mounted) {
      _rt.apply(updated);
      if (s.session != null) {
        ref.invalidate(sessionDetailProvider(s.session!.id));
      }
    }
    final trx = updated.transaction;
    if (trx == null) {
      throw const ApiException(
        'Server belum mendukung bayar di muka. Perbarui server dulu.',
      );
    }
    return trx;
  }

  /// [memberTime]: main memakai saldo waktu member ([minutes] null = semua).
  Future<bool> start(
    Station s, {
    required String mode,
    String? packageId,
    int? minutes,
    String customer = '',
    String note = '',
    String? memberId,
    bool memberTime = false,
  }) => _run(
    s,
    '/stations/${s.id}/start',
    _startBody(
      mode: mode,
      packageId: packageId,
      minutes: minutes,
      customer: customer,
      note: note,
      memberId: memberId,
      memberTime: memberTime,
    ),
    '${s.name} mulai main',
    memberTime
        ? 'Saldo waktu member dipakai. Sisanya kembali bila dihentikan lebih awal.'
        : 'Layar TV sudah terbuka untuk pemain.',
  );

  static Map<String, Object?> _startBody({
    required String mode,
    String? packageId,
    int? minutes,
    String customer = '',
    String note = '',
    String? memberId,
    bool memberTime = false,
  }) => {
    'billing_mode': mode,
    'package_id': ?packageId,
    'minutes': ?minutes,
    'member_id': ?memberId,
    if (memberTime) 'use_member_time': true,
    'customer_name': customer,
    'note': note,
  };

  /// Bayar di muka lalu mulai (paket / durasi).
  Future<Transaction> startPaid(
    Station s,
    PayInput pay, {
    String? packageId,
    int? minutes,
    String customer = '',
    String note = '',
    String? memberId,
  }) => _paid(s, '/stations/${s.id}/start', {
    ..._startBody(
      mode: 'package',
      packageId: packageId,
      minutes: minutes,
      customer: customer,
      note: note,
      memberId: memberId,
    ),
    'pay': _payBody(pay),
  });

  Future<bool> extend(
    Station s, {
    String? packageId,
    int? minutes,
    bool memberTime = false,
  }) => _run(
    s,
    _session(s, 'extend'),
    _extendBody(packageId, minutes, memberTime: memberTime),
    'Waktu ${s.name} ditambah',
  );

  /// Tambah waktu dan langsung bayar kekurangannya.
  Future<Transaction> extendPaid(
    Station s,
    PayInput pay, {
    String? packageId,
    int? minutes,
  }) => _paid(s, _session(s, 'extend'), {
    ..._extendBody(packageId, minutes),
    'pay': _payBody(pay),
  });

  /// Lunasi kekurangan sesi tanpa menghentikannya.
  Future<Transaction> payDue(Station s, PayInput pay) =>
      _paid(s, _session(s, 'pay'), _payBody(pay));

  Future<bool> pause(Station s) => _run(
    s,
    _session(s, 'pause'),
    null,
    '${s.name} dijeda',
    'Timer berhenti sampai dilanjutkan.',
  );

  Future<bool> resume(Station s) =>
      _run(s, _session(s, 'resume'), null, '${s.name} lanjut main');

  Future<bool> stop(BuildContext context, Station s) async {
    final session = s.session;
    final settled =
        session != null && session.prepaid && (session.amountDue ?? 0) == 0;
    final ok = await confirm(
      context,
      title: 'Stop ${s.name}?',
      message: settled
          ? 'Sesi ini sudah dibayar di muka. Timer berhenti, layar TV terkunci, dan stasiun langsung kosong. Sisa waktu tidak dikembalikan.'
          : (session?.memberMinutes ?? 0) > 0
          ? 'Timer berhenti dan layar terkunci. Sisa waktu yang belum terpakai kembali ke saldo waktu member, bisa dipakai lain kali.'
          : 'Timer berhenti dan layar TV terkunci. Tagihan dibekukan lalu bisa langsung dibayar.',
      confirmLabel: 'Stop sekarang',
    );
    return ok &&
        await _run(
          s,
          _session(s, 'stop'),
          null,
          settled ? '${s.name} selesai' : '${s.name} dihentikan',
          settled
              ? 'Sudah dibayar di muka, stasiun kosong lagi.'
              : 'Tagihan dibekukan, siap dibayar.',
        );
  }

  Future<bool> cancel(BuildContext context, Station s) async {
    final paid = s.session?.prepaid ?? false ? s.session!.paidAmount : 0;
    final ok = await confirm(
      context,
      title: paid > 0
          ? 'Batalkan sesi yang sudah dibayar?'
          : 'Batalkan sesi tanpa tagihan?',
      message: paid > 0
          ? 'Pembayaran di muka ikut dibatalkan: kembalikan uang ${Fmt.rupiah(paid)} ke pelanggan (bayar pakai saldo member kembali otomatis). Pesanan F&B dihapus dan stoknya dikembalikan.'
          : 'Dipakai bila salah mulai. Sesi dicatat sebagai batal, pesanan F&B dihapus dan stoknya dikembalikan.',
      confirmLabel: 'Batalkan sesi',
      danger: true,
    );
    if (!ok) return false;
    final done = await _run(
      s,
      _session(s, 'cancel'),
      null,
      'Sesi ${s.name} dibatalkan',
    );
    if (done && ref.mounted) {
      ref.invalidate(productsProvider);
      if (paid > 0) ref.read(refreshSignal('transactions').notifier).bump();
    }
    return done;
  }

  Future<bool> move(Station s, Station target) async {
    final ok = await _run(s, _session(s, 'move'), {
      'station_id': target.id,
    }, 'Pindah ke ${target.name}');
    if (ok && ref.mounted) await _rt.refresh();
    return ok;
  }

  /// Tambah satu baris pesanan; galat dilempar ke pemanggil.
  Future<void> addOrder(PlaySession session, String productId, int qty) =>
      _api.post('/sessions/${session.id}/orders', {
        'product_id': productId,
        'qty': qty,
      });

  Future<void> afterOrders(PlaySession session) async {
    if (!ref.mounted) return;
    ref
      ..invalidate(sessionDetailProvider(session.id))
      ..invalidate(productsProvider);
    await _rt.refresh();
  }

  Future<void> removeOrder(PlaySession session, SessionOrder o) async {
    try {
      await _api.delete('/sessions/${session.id}/orders/${o.id}');
      Toast.success(
        'Pesanan dihapus',
        '${o.qty}× ${o.productName} · stok dikembalikan.',
      );
      await afterOrders(session);
    } on ApiException catch (e) {
      Toast.error('Gagal', e.message);
    }
  }

  /// Rincian tagihan terbaru; null bila stasiunnya masih diproses.
  Future<PlaySession?> fetchSession(Station s) async {
    final live = s.session!;
    if (state.contains(s.id)) return null;
    state = {...state, s.id};
    try {
      return await _api.get('/sessions/${live.id}', PlaySession.fromJson);
    } on Object {
      return live; // rincian dari potret terakhir
    } finally {
      if (ref.mounted) state = {...state}..remove(s.id);
    }
  }

  Future<Transaction> checkout(PlaySession session, PayInput i) async {
    final data = await _api.post(
      '/sessions/${session.id}/checkout',
      _payBody(i),
    );
    if (ref.mounted) unawaited(_rt.refresh());
    return Transaction.fromJson((data as Map).cast());
  }

  Future<bool> power(Station s, {required bool on}) => _send(
    '/stations/${s.id}/power',
    {'action': on ? 'on' : 'off'},
    '${s.name} ${on ? 'dinyalakan' : 'dimatikan'}',
    message:
        'Perintah daya (${s.iotProvider.isEmpty ? 'IoT' : s.iotProvider}) terkirim.',
    failed: 'Kontrol daya gagal',
  );

  Future<bool> identify(String deviceId) => _send(
    '/devices/$deviceId/identify',
    null,
    'Layar TV sedang menampilkan namanya',
  );

  Future<bool> message(String deviceId, String text) => _send(
    '/devices/$deviceId/message',
    {'text': text},
    'Pesan terkirim ke TV',
  );

  /// Perintah jarak jauh ke PC warnet: lock, restart, shutdown.
  Future<void> pcCommand(
    BuildContext context,
    DeviceBrief d,
    String command,
  ) async {
    final t = _pcCommands[command]!;
    if (command != 'lock') {
      final ok = await confirm(
        context,
        title: '${t.title} ${d.name}?',
        message: t.message,
        confirmLabel: t.title,
        danger: true,
      );
      if (!ok) return;
    }
    final ok = await _send('/devices/${d.id}/command', {
      'command': command,
    }, t.ok);
    if (ok && ref.mounted) {
      ref.invalidate(devicesProvider);
      unawaited(_rt.refresh());
    }
  }
}
