import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';

/// Pemancar IR Broadlink (RM mini 3, RM4 mini, RM4 pro) lewat UDP lokal, tanpa
/// akun atau internet. Alat harus sudah tersambung ke WiFi rental lewat
/// aplikasi Broadlink, dengan "kunci perangkat" dimatikan.
class BroadlinkClient {
  BroadlinkClient({this.port = 80, this.timeout = const Duration(seconds: 3)});

  final int port;
  final Duration timeout;
  final _sessions = <String, _Session>{};
  int _count = Random().nextInt(0x7fff);

  static final Uint8List _initKey = _hex('097628343fe99e23765c1513accf8b02');
  static final Uint8List _iv = _hex('562e17996d093d28ddb3ba695a2e6f58');

  static const _cmdSend = 0x02;
  static const _cmdLearn = 0x03;
  static const _cmdCheck = 0x04;

  /// Pancarkan satu kode tombol (base64). Tidak dikirim ulang otomatis:
  /// tombol daya yang terkirim dua kali akan membatalkan dirinya sendiri.
  Future<void> send(String host, String code) async {
    await _withSession(host, (s) => _command(s, _cmdSend, base64Decode(code)));
  }

  /// Masuk mode rekam lalu tunggu tombol remote ditekan.
  Future<String> learn(
    String host, {
    Duration window = const Duration(seconds: 14),
    Duration poll = const Duration(seconds: 1),
  }) async {
    final deadline = DateTime.now().add(window);
    await _withSession(host, (s) => _command(s, _cmdLearn));
    while (DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(poll);
      try {
        final data = await _command(_sessions[host]!, _cmdCheck);
        if (data.isNotEmpty) return base64Encode(data);
      } on _DeviceError {
        // Belum ada tombol yang ditekan.
      } on TvControlException {
        // Satu paket UDP hilang; coba lagi sampai waktunya habis.
      }
    }
    throw const TvControlException(
      'Tidak ada tombol yang terekam. Arahkan remote ke alat IR dari dekat '
      'lalu ulangi.',
    );
  }

  /// Cari alat di jaringan ini.
  Future<List<TvFoundDevice>> discover({
    Duration wait = const Duration(seconds: 4),
  }) async {
    final found = <String, TvFoundDevice>{};
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket
      ..broadcastEnabled = true
      ..listen((event) {
        if (event != RawSocketEvent.read) return;
        final d = socket.receive();
        if (d == null || d.data.length < 0x40) return;
        final host = d.address.address;
        found[host] = TvFoundDevice(host: host, name: _name(d.data));
      });
    try {
      final hello = _hello(socket.port);
      for (var i = 0; i < 2; i++) {
        socket.send(hello, InternetAddress('255.255.255.255'), port);
        await Future<void>.delayed(wait ~/ 2);
      }
    } on SocketException {
      throw const TvControlException('Perangkat ini tidak tersambung ke WiFi.');
    } finally {
      socket.close();
    }
    return found.values.toList();
  }

  // ── Sesi ──────────────────────────────────────────────────────────────────

  /// Jalankan [run]; bila alat sudah lupa sesinya (baru dinyalakan ulang),
  /// masuk sekali lagi.
  Future<T> _withSession<T>(
    String host,
    Future<T> Function(_Session s) run,
  ) async {
    final known = _sessions[host];
    if (known != null) {
      try {
        return await run(known);
      } on _DeviceError {
        _sessions.remove(host);
      }
    }
    final fresh = _sessions[host] = await _login(host);
    try {
      return await run(fresh);
    } on _DeviceError catch (e) {
      throw TvControlException('Alat IR menolak perintah (kode ${e.code}).');
    }
  }

  Future<_Session> _login(String host) async {
    final hello = await _exchange(host, _hello(0), resend: true);
    if (hello.length < 0x40) {
      throw const TvControlException('Alat di alamat itu bukan Broadlink.');
    }
    final type = hello[0x34] | hello[0x35] << 8;
    final session = _Session(
      host: host,
      type: type,
      mac: Uint8List.fromList(hello.sublist(0x3a, 0x40)),
      key: _initKey,
    );
    final payload = Uint8List(0x50)
      ..fillRange(0x04, 0x14, 0x31)
      ..[0x1e] = 0x01
      ..[0x2d] = 0x01
      ..setAll(0x30, ascii.encode('Sissi'));
    final Uint8List data;
    try {
      data = await _request(session, 0x65, payload, resend: true);
    } on _DeviceError {
      throw const TvControlException(
        'Alat IR terkunci. Matikan "Kunci perangkat" di aplikasi Broadlink.',
      );
    }
    if (data.length < 0x14) {
      throw const TvControlException('Jawaban alat IR tidak dikenali.');
    }
    return session
      ..id = ByteData.sublistView(data).getUint32(0, Endian.little)
      ..key = Uint8List.fromList(data.sublist(0x04, 0x14));
  }

  Future<Uint8List> _command(_Session s, int command, [List<int>? data]) async {
    final body = data ?? const <int>[];
    final Uint8List payload;
    if (s.legacy) {
      payload = Uint8List(4 + body.length)
        ..[0] = command
        ..setAll(4, body);
      final res = await _request(s, 0x6a, payload);
      return res.length > 4 ? Uint8List.sublistView(res, 4) : Uint8List(0);
    }
    final length = body.length + 4;
    payload = Uint8List(6 + body.length)
      ..[0] = length & 0xff
      ..[1] = length >> 8
      ..[2] = command
      ..setAll(6, body);
    final res = await _request(s, 0x6a, payload);
    if (res.length < 6) return Uint8List(0);
    final end = min(res.length, (res[0] | res[1] << 8) + 2);
    return end > 6 ? Uint8List.sublistView(res, 6, end) : Uint8List(0);
  }

  // ── Paket ─────────────────────────────────────────────────────────────────

  Future<Uint8List> _request(
    _Session s,
    int packetType,
    Uint8List payload, {
    bool resend = false,
  }) async {
    _count = ((_count + 1) | 0x8000) & 0xffff;
    final padded = Uint8List((payload.length + 15) ~/ 16 * 16)
      ..setAll(0, payload);
    final packet = Uint8List(0x38 + padded.length)
      ..setAll(0, const [0x5a, 0xa5, 0xaa, 0x55, 0x5a, 0xa5, 0xaa, 0x55]);
    final view = ByteData.sublistView(packet)
      ..setUint16(0x24, s.type, Endian.little)
      ..setUint16(0x26, packetType, Endian.little)
      ..setUint16(0x28, _count, Endian.little)
      ..setUint32(0x30, s.id, Endian.little)
      ..setUint16(0x34, _checksum(payload), Endian.little);
    packet
      ..setAll(0x2a, s.mac)
      ..setAll(0x38, _aes(padded, s.key, encrypt: true));
    view.setUint16(0x20, _checksum(packet), Endian.little);

    final res = await _exchange(s.host, packet, resend: resend);
    if (res.length < 0x38) {
      throw const TvControlException('Jawaban alat IR tidak dikenali.');
    }
    final error = ByteData.sublistView(res).getInt16(0x22, Endian.little);
    if (error != 0) throw _DeviceError(error);
    final body = res.sublist(0x38);
    return _aes(
      Uint8List.sublistView(body, 0, body.length ~/ 16 * 16),
      s.key,
      encrypt: false,
    );
  }

  Future<Uint8List> _exchange(
    String host,
    Uint8List packet, {
    required bool resend,
  }) async {
    RawDatagramSocket? socket;
    Timer? again;
    try {
      final address =
          InternetAddress.tryParse(host) ??
          (await InternetAddress.lookup(
            host,
            type: InternetAddressType.IPv4,
          )).first;
      final udp = socket = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        0,
      );
      final reply = Completer<Uint8List>();
      udp
        ..listen(
          (event) {
            if (event != RawSocketEvent.read) return;
            final d = udp.receive();
            if (d != null && !reply.isCompleted) reply.complete(d.data);
          },
          onError: (Object e) {
            if (!reply.isCompleted) reply.completeError(e);
          },
        )
        ..send(packet, address, port);
      if (resend) {
        again = Timer.periodic(
          const Duration(seconds: 1),
          (_) => udp.send(packet, address, port),
        );
      }
      return await reply.future.timeout(timeout);
    } on TimeoutException {
      throw TvControlException(
        'Alat IR di $host tidak merespons. Pastikan menyala dan satu WiFi '
        'dengan STB.',
      );
    } on SocketException {
      throw TvControlException('Alat IR di $host tidak terjangkau.');
    } finally {
      again?.cancel();
      socket?.close();
    }
  }

  static Uint8List _hello(int localPort) {
    final now = DateTime.now();
    final packet = Uint8List(0x30);
    final view = ByteData.sublistView(packet)
      ..setInt32(0x08, now.timeZoneOffset.inHours, Endian.little)
      ..setUint16(0x0c, now.year, Endian.little);
    packet
      ..[0x0e] = now.minute
      ..[0x0f] = now.hour
      ..[0x10] = now.year % 100
      ..[0x11] = now.weekday
      ..[0x12] = now.day
      ..[0x13] = now.month
      ..[0x26] = 0x06;
    view
      ..setUint16(0x1c, localPort, Endian.little)
      ..setUint16(0x20, _checksum(packet), Endian.little);
    return packet;
  }

  static String _name(Uint8List hello) {
    final raw = hello.sublist(0x40).takeWhile((b) => b != 0).toList();
    final name = utf8.decode(raw, allowMalformed: true).trim();
    return name.isEmpty ? 'Broadlink' : name;
  }

  static int _checksum(Uint8List bytes) =>
      bytes.fold(0xbeaf, (sum, b) => sum + b) & 0xffff;

  static Uint8List _aes(
    Uint8List data,
    Uint8List key, {
    required bool encrypt,
  }) {
    final cipher = CBCBlockCipher(AESEngine())
      ..init(encrypt, ParametersWithIV(KeyParameter(key), _iv));
    final out = Uint8List(data.length);
    for (var i = 0; i < data.length; i += 16) {
      cipher.processBlock(data, i, out, i);
    }
    return out;
  }

  static Uint8List _hex(String s) => Uint8List.fromList([
    for (var i = 0; i < s.length; i += 2)
      int.parse(s.substring(i, i + 2), radix: 16),
  ]);
}

class _Session {
  _Session({
    required this.host,
    required this.type,
    required this.mac,
    required this.key,
  });

  final String host;
  final int type;

  /// Urutan byte persis seperti di jawaban alat.
  final Uint8List mac;
  Uint8List key;
  int id = 0;

  /// Seri RM lama (0x27xx) memakai susunan perintah tanpa panjang data.
  bool get legacy => type >> 8 == 0x27;
}

/// Alat menjawab dengan kode kesalahan.
class _DeviceError implements Exception {
  const _DeviceError(this.code);
  final int code;
}
