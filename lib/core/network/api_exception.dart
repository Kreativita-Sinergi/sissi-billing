import 'package:dio/dio.dart';

/// Kegagalan jaringan/API dalam bentuk yang siap ditampilkan.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.isNetwork = false});

  factory ApiException.from(Object error) {
    if (error is ApiException) return error;
    if (error is DioException) {
      final response = error.response;
      if (response == null) {
        return const ApiException(
          'Server tidak terjangkau. Periksa jaringan.',
          isNetwork: true,
        );
      }
      final body = response.data;
      var message = 'Terjadi kesalahan (${response.statusCode}).';
      if (body is Map && body['message'] is String) {
        message = body['message'] as String;
      }
      return ApiException(message, statusCode: response.statusCode);
    }
    return ApiException(error.toString());
  }

  final String message;
  final int? statusCode;
  final bool isNetwork;

  /// Token perangkat tidak dikenal lagi (TV dihapus) → daftar ulang.
  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => 'ApiException($statusCode): $message';
}
