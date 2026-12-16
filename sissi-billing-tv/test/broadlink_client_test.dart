import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pointycastle/export.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';
import 'package:sissi_billing_tv/features/tv_control/services/broadlink_client.dart';

Uint8List hex(String s) => Uint8List.fromList([
  for (var i = 0; i < s.length; i += 2)
    int.parse(s.substring(i, i + 2), radix: 16),
]);

/// Broadlink tiruan: ditulis terpisah dari kliennya supaya kesalahan susunan
/// paket ketahuan.
class FakeBroadlink {
  FakeBroadlink(this.type, {this.locked = false});

  final int type;
  final bool locked;
  late final RawDatagramSocket socket;
  final sent = <List<int>>[];
  final Uint8List iv = hex('562e17996d093d28ddb3ba695a2e6f58');
  final Uint8List initKey = hex('097628343fe99e23765c1513accf8b02');
  final Uint8List sessionKey = hex('00112233445566778899aabbccddeeff');
  int sessionId = 7;
  int checks = 0;
  bool get legacy => type >> 8 == 0x27;

  Future<void> start() async {
    socket = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
    socket.listen((e) {
      if (e != RawSocketEvent.read) return;
      final d = socket.receive();
      if (d != null) socket.send(answer(d.data), d.address, d.port);
    });
  }

  Uint8List crypt(Uint8List data, Uint8List key, {required bool encrypt}) {
    final c = CBCBlockCipher(AESEngine())
      ..init(encrypt, ParametersWithIV(KeyParameter(key), iv));
    final out = Uint8List(data.length);
    for (var i = 0; i < data.length; i += 16) {
      c.processBlock(data, i, out, i);
    }
    return out;
  }

  int sum(List<int> b) => b.fold(0xbeaf, (a, x) => a + x) & 0xffff;

  Uint8List answer(Uint8List p) {
    final v = ByteData.sublistView(p);
    final check = v.getUint16(0x20, Endian.little);
    final zeroed = Uint8List.fromList(p)
      ..[0x20] = 0
      ..[0x21] = 0;
    expect(check, sum(zeroed), reason: 'checksum paket');
    if (p.length == 0x30) {
      expect(p[0x26], 6);
      return Uint8List(0x80)
        ..[0x34] = type & 0xff
        ..[0x35] = type >> 8
        ..setAll(0x3a, [1, 2, 3, 4, 5, 6])
        ..setAll(0x40, utf8.encode('IR Kamar 1'));
    }
    expect(p.sublist(0, 8), hex('5aa5aa555aa5aa55'));
    expect(p.sublist(0x2a, 0x30), [1, 2, 3, 4, 5, 6]);
    expect(v.getUint16(0x24, Endian.little), type);
    final packetType = v.getUint16(0x26, Endian.little);
    final id = v.getUint32(0x30, Endian.little);
    if (packetType == 0x65) {
      if (locked) return reply(Uint8List(16), initKey, error: -7);
      final body = Uint8List(0x20);
      ByteData.sublistView(body).setUint32(0, sessionId, Endian.little);
      body.setAll(4, sessionKey);
      return reply(body, initKey);
    }
    expect(packetType, 0x6a);
    if (id != sessionId) return reply(Uint8List(16), sessionKey, error: -7);
    final data = crypt(p.sublist(0x38), sessionKey, encrypt: false);
    final int command;
    final List<int> payload;
    if (legacy) {
      command = ByteData.sublistView(data).getUint32(0, Endian.little);
      payload = data.sublist(4);
    } else {
      final length = ByteData.sublistView(data).getUint16(0, Endian.little);
      command = ByteData.sublistView(data).getUint32(2, Endian.little);
      payload = data.sublist(6, length + 2);
    }
    switch (command) {
      case 2:
        sent.add(payload);
      case 4:
        if (++checks < 3) return reply(Uint8List(16), sessionKey, error: -10);
        const code = [0x26, 0x00, 0x02, 0x00, 0xaa, 0xbb];
        return legacy
            ? reply([4, 0, 0, 0, ...code], sessionKey)
            : reply([code.length + 4, 0, 4, 0, 0, 0, ...code], sessionKey);
    }
    return reply(
      legacy ? [command, 0, 0, 0] : [4, 0, command, 0, 0, 0],
      sessionKey,
    );
  }

  Uint8List reply(List<int> body, Uint8List key, {int error = 0}) {
    final padded = Uint8List((body.length + 15) ~/ 16 * 16)..setAll(0, body);
    final out = Uint8List(0x38 + padded.length)
      ..setAll(0x38, crypt(padded, key, encrypt: true));
    ByteData.sublistView(out).setInt16(0x22, error, Endian.little);
    return out;
  }
}

void main() {
  const host = '127.0.0.1';

  for (final type in [0x2737, 0x520c]) {
    test('sends and learns codes on 0x${type.toRadixString(16)}', () async {
      final fake = FakeBroadlink(type);
      await fake.start();
      addTearDown(fake.socket.close);
      final client = BroadlinkClient(port: fake.socket.port);

      await client.send(host, base64Encode([0x26, 0, 2, 0, 9, 9]));
      expect(fake.sent.single.take(6), [0x26, 0, 2, 0, 9, 9]);

      // Alat dinyalakan ulang: sesi lama ditolak, klien masuk lagi.
      fake.sessionId = 9;
      await client.send(host, base64Encode([1, 2, 3, 4]));
      expect(fake.sent, hasLength(2));

      final code = await client.learn(
        host,
        poll: const Duration(milliseconds: 5),
      );
      expect(base64Decode(code).take(6), [0x26, 0, 2, 0, 0xaa, 0xbb]);
    });
  }

  test('explains a locked or silent device', () async {
    final fake = FakeBroadlink(0x520c, locked: true);
    await fake.start();
    await expectLater(
      BroadlinkClient(port: fake.socket.port).send(host, 'AAAA'),
      throwsA(
        isA<TvControlException>().having(
          (e) => e.message,
          'message',
          contains('terkunci'),
        ),
      ),
    );
    final port = fake.socket.port;
    fake.socket.close();
    await expectLater(
      BroadlinkClient(
        port: port,
        timeout: const Duration(milliseconds: 200),
      ).send(host, 'AAAA'),
      throwsA(isA<TvControlException>()),
    );
  });
}
