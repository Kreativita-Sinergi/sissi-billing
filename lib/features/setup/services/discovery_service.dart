import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/config/app_config.dart';
import 'package:sissi_billing_tv/core/network/dio_client.dart';
import 'package:sissi_billing_tv/features/setup/models/discovered_server.dart';

part 'discovery_service.g.dart';

/// Mencari server di LAN lewat broadcast UDP `SISSI_BILLING_DISCOVER` ke
/// port 47900. Server menjawab `{"service":"sissi-billing","name":..,"port":..}`
/// dan alamatnya = IP pengirim jawaban.
class DiscoveryService {
  /// Mengirim probe beberapa kali selama [timeout] dan memancarkan setiap
  /// server unik yang menjawab.
  Stream<DiscoveredServer> discover({
    Duration timeout = AppConfig.discoveryTimeout,
  }) async* {
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket.broadcastEnabled = true;
    final controller = StreamController<DiscoveredServer>();
    final seen = <String>{};

    final sub = socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      final datagram = socket.receive();
      if (datagram == null) return;
      final server = _parseReply(datagram);
      if (server != null && seen.add(server.address)) controller.add(server);
    });

    final targets = await _broadcastTargets();
    final probe = utf8.encode(AppConfig.discoveryProbe);
    void sendProbe() {
      for (final target in targets) {
        try {
          socket.send(probe, target, AppConfig.discoveryPort);
        } on Object {
          // Antarmuka tertentu menolak broadcast; coba target lain.
        }
      }
    }

    sendProbe();
    final resend = Timer.periodic(
      const Duration(milliseconds: 800),
      (_) => sendProbe(),
    );
    final stop = Timer(timeout, () async {
      resend.cancel();
      await sub.cancel();
      socket.close();
      await controller.close();
    });

    try {
      yield* controller.stream;
    } finally {
      resend.cancel();
      stop.cancel();
      await sub.cancel();
      socket.close();
    }
  }

  DiscoveredServer? _parseReply(Datagram datagram) {
    try {
      final json = jsonDecode(utf8.decode(datagram.data));
      if (json is! Map<String, dynamic>) return null;
      if (json['service'] != AppConfig.discoveryService) return null;
      final port = (json['port'] as num?)?.toInt() ?? AppConfig.defaultPort;
      final name = (json['name'] as String?)?.trim();
      return DiscoveredServer(
        name: name == null || name.isEmpty ? 'Sissi Billing' : name,
        host: datagram.address.address,
        port: port,
      );
    } on Object {
      return null;
    }
  }

  /// 255.255.255.255 plus broadcast /24 tiap antarmuka IPv4 (sebagian router
  /// / firmware TV tidak meneruskan broadcast global).
  Future<List<InternetAddress>> _broadcastTargets() async {
    final targets = <String>{'255.255.255.255'};
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          final parts = addr.address.split('.');
          if (parts.length == 4) {
            targets.add('${parts[0]}.${parts[1]}.${parts[2]}.255');
          }
        }
      }
    } on Object {
      // Abaikan; broadcast global tetap dicoba.
    }
    return targets.map(InternetAddress.new).toList();
  }

  /// Memastikan [serverUrl] adalah server Sissi Billing yang hidup. Setiap
  /// jawaban HTTP (termasuk 401) dianggap terjangkau.
  Future<bool> probe(String serverUrl) async {
    final dio = buildDio(serverUrl)
      ..options.connectTimeout = const Duration(seconds: 4)
      ..options.receiveTimeout = const Duration(seconds: 4);
    try {
      await dio.get<dynamic>('/device/state');
      return true;
    } on DioException catch (e) {
      return e.response != null;
    } finally {
      dio.close();
    }
  }
}

@Riverpod(keepAlive: true)
DiscoveryService discoveryService(Ref ref) => DiscoveryService();
