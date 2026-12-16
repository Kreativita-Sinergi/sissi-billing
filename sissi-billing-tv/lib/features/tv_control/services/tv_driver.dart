import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:sissi_billing_tv/core/platform/tv_native.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';
import 'package:sissi_billing_tv/features/tv_control/services/broadlink_client.dart';

part 'tv_driver.g.dart';

/// Mengirim satu perintah ke TV sesuai cara yang dipilih kasir. Berhasil
/// berarti perintah terkirim, bukan TV pasti menurut: IR dan CEC tidak
/// melaporkan keadaan layar.
class TvDriver {
  TvDriver(this._native, {BroadlinkClient? broadlink, Dio? dio})
    : broadlink = broadlink ?? BroadlinkClient(),
      _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 4),
              receiveTimeout: const Duration(seconds: 4),
              sendTimeout: const Duration(seconds: 4),
              responseType: ResponseType.plain,
            ),
          );

  final TvNative _native;
  final BroadlinkClient broadlink;
  final Dio _dio;

  Future<void> run(TvControl control, String command) async {
    if (control.mode == TvMode.cec) {
      final ok = await _native.sendCec(
        cecFrames(command, psPort: control.psPort, stbPort: control.stbPort),
        oneTouchPlay: command == TvCommand.billing || command == TvCommand.on,
      );
      if (!ok) {
        throw const TvControlException(
          'STB ini tidak memberi akses HDMI-CEC ke aplikasi. Pakai alat IR.',
        );
      }
      return;
    }
    final steps = control.commands[command] ?? const <TvStep>[];
    if (steps.isEmpty) {
      throw TvControlException(
        'Perintah "${TvCommand.label(command)}" belum diatur.',
      );
    }
    for (final (i, step) in steps.indexed) {
      if (control.mode == TvMode.broadlink) {
        await broadlink.send(control.host, step.code);
      } else {
        await _http(step, control.token);
      }
      if (i < steps.length - 1) {
        await Future<void>.delayed(Duration(milliseconds: step.delayMs));
      }
    }
  }

  Future<void> _http(TvStep step, String token) async {
    final uri = Uri.parse(step.url);
    try {
      final body = step.body.trim();
      final res = await _dio.requestUri<String>(
        uri,
        data: step.method == 'GET' || body.isEmpty ? null : body,
        options: Options(
          method: step.method,
          contentType: body.startsWith('{') || body.startsWith('[')
              ? Headers.jsonContentType
              : Headers.textPlainContentType,
          headers: {
            if (token.isNotEmpty)
              'Authorization': token.contains(' ') ? token : 'Bearer $token',
          },
        ),
      );
      // Tasmota menjawab 200 walau perintahnya salah.
      if (uri.path.endsWith('/cm') && _tasmotaError.hasMatch(res.data ?? '')) {
        throw const TvControlException(
          'Tasmota menolak perintah. Periksa isi cmnd atau passwordnya.',
        );
      }
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      throw TvControlException(
        status == null
            ? 'Alat di ${uri.host} tidak terjangkau dari STB.'
            : 'Alat di ${uri.host} menolak perintah (HTTP $status).',
      );
    }
  }

  static final _tasmotaError = RegExp(
    r'"Command"\s*:\s*"(Unknown|Error)"|"WARNING"|Invalid JSON',
    caseSensitive: false,
  );
}

/// Pesan HDMI-CEC mentah (hex) dari STB sebagai perangkat pemutar (alamat 4).
/// Untuk PlayStation, STB mengumumkan port PS sebagai sumber aktif.
List<String> cecFrames(
  String command, {
  required int psPort,
  required int stbPort,
}) => switch (command) {
  TvCommand.ps => ['4f 82 ${psPort}0 00'],
  TvCommand.billing => ['40 04', '4f 82 ${stbPort}0 00'],
  TvCommand.on => ['40 04'],
  TvCommand.off => ['40 36'],
  _ => const [],
};

@Riverpod(keepAlive: true)
TvDriver tvDriver(Ref ref) => TvDriver(ref.read(tvNativeProvider));
