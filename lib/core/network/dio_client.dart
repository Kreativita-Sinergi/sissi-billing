import 'package:dio/dio.dart';
import 'package:sissi_billing_pc/core/config/app_config.dart';

/// Dio untuk server Sissi Billing di [serverUrl] (mis. `http://192.168.1.5:8080`).
/// [tokenReader] dibaca setiap request, jadi token baru langsung terpakai.
Dio buildDio(String serverUrl, {String? Function()? tokenReader}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: '$serverUrl${AppConfig.apiPrefix}',
      connectTimeout: const Duration(seconds: 6),
      receiveTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      contentType: Headers.jsonContentType,
    ),
  );
  if (tokenReader != null) {
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = tokenReader();
          if (token != null && token.isNotEmpty) {
            options.headers['X-Device-Token'] = token;
          }
          handler.next(options);
        },
      ),
    );
  }
  return dio;
}
