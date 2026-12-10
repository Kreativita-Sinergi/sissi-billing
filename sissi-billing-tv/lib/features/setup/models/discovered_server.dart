import 'package:freezed_annotation/freezed_annotation.dart';

part 'discovered_server.freezed.dart';

/// Server Sissi Billing yang menjawab broadcast UDP.
@freezed
abstract class DiscoveredServer with _$DiscoveredServer {
  const factory DiscoveredServer({
    required String name,
    required String host,
    required int port,
  }) = _DiscoveredServer;

  const DiscoveredServer._();

  String get url => 'http://$host:$port';
  String get address => '$host:$port';
}
