import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sissi_billing_owner/core/auth/auth_controller.dart';
import 'package:sissi_billing_owner/core/config/app_config.dart';
import 'package:sissi_billing_owner/core/models/models.dart';
import 'package:sissi_billing_owner/core/utils/tenant_access.dart';
import 'package:sissi_billing_owner/shared/widgets/toast.dart';

typedef Json = Map<String, dynamic>;

/// Galat API dengan pesan yang siap ditampilkan.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.status = 0,
    this.isNetwork = false,
    this.code,
  });
  final String message;
  final int status;
  final bool isNetwork;

  /// `error.code` dari server (mis. FORBIDDEN, VALIDATION_ERROR).
  final String? code;

  @override
  String toString() => message;
}

String errorMessage(Object? e) =>
    e is ApiException ? e.message : 'Terjadi kesalahan';

/// Satu halaman daftar: isi + `pagination` + `summary` (mentah).
class Paged<T> {
  const Paged(this.items, this.pagination, this.summary);
  final List<T> items;
  final Pagination? pagination;
  final Json? summary;
}

/// Klien REST server billing. Semua respons dibungkus `{status, message, data}`.
class Api {
  Api(this.dio);
  final Dio dio;

  Future<Json> _send(
    String method,
    String path, {
    Object? body,
    Map<String, dynamic>? params,
  }) async {
    final Response<dynamic> res;
    try {
      res = await dio.request<dynamic>(
        path,
        data: body,
        queryParameters: params == null
            ? null
            : ({...params}..removeWhere((_, v) => v == null)),
        options: Options(method: method),
      );
    } on DioException catch (e) {
      throw toApiException(e);
    }
    final data = res.data;
    if (data is! Map) {
      throw const ApiException('Jawaban server tidak dikenali.');
    }
    final env = data.cast<String, dynamic>();
    if (env['status'] != true) {
      throw ApiException(env['message'] as String? ?? 'Permintaan gagal');
    }
    return env;
  }

  static ApiException toApiException(DioException e) {
    final res = e.response;
    if (res == null) {
      return const ApiException(
        'Server tidak terjangkau. Periksa koneksi internet.',
        isNetwork: true,
      );
    }
    final body = res.data;
    final status = res.statusCode ?? 0;
    final err = body is Map ? body['error'] : null;
    String? text(Object? v) => v is String && v.isNotEmpty ? v : null;
    return ApiException(
      text(body is Map ? body['message'] : null) ??
          text(err is Map ? err['details'] : null) ??
          'Permintaan gagal ($status)',
      status: status,
      code: text(err is Map ? err['code'] : null),
    );
  }

  static List<T> _list<T>(Object? data, T Function(Json) from) => [
    for (final e in (data as List<dynamic>?) ?? const <dynamic>[])
      from((e as Map).cast<String, dynamic>()),
  ];

  Future<T> get<T>(
    String path,
    T Function(Json) from, {
    Map<String, dynamic>? params,
  }) async {
    final env = await _send('GET', path, params: params);
    return from((env['data'] as Map).cast<String, dynamic>());
  }

  /// `data` boleh null (mis. `/shifts/current`).
  Future<T?> getOrNull<T>(String path, T Function(Json) from) async {
    final data = (await _send('GET', path))['data'];
    return data is Map ? from(data.cast<String, dynamic>()) : null;
  }

  Future<List<T>> list<T>(
    String path,
    T Function(Json) from, {
    Map<String, dynamic>? params,
  }) async => _list((await _send('GET', path, params: params))['data'], from);

  Future<Paged<T>> paged<T>(
    String path,
    T Function(Json) from, {
    Map<String, dynamic>? params,
  }) async {
    final env = await _send('GET', path, params: params);
    final p = env['pagination'];
    final s = env['summary'];
    return Paged(
      _list(env['data'], from),
      p is Map ? Pagination.fromJson(p.cast()) : null,
      s is Map ? s.cast() : null,
    );
  }

  /// Kirim perubahan; mengembalikan `data` mentah (Map, List, atau null).
  Future<dynamic> post(String path, [Object? body]) async => (await _send(
    'POST',
    path,
    body: body ?? const <String, dynamic>{},
  ))['data'];
  Future<dynamic> put(String path, [Object? body]) async => (await _send(
    'PUT',
    path,
    body: body ?? const <String, dynamic>{},
  ))['data'];
  Future<dynamic> patch(String path, [Object? body]) async => (await _send(
    'PATCH',
    path,
    body: body ?? const <String, dynamic>{},
  ))['data'];
  Future<dynamic> delete(String path) async =>
      (await _send('DELETE', path))['data'];
}

final apiProvider = Provider<Api>((ref) {
  final server = ref.watch(authProvider.select((s) => s.serverUrl));
  final token = ref.watch(authProvider.select((s) => s.token));
  final auth = ref.read(authProvider.notifier);
  final dio = Dio(
    BaseOptions(
      baseUrl: '$server${AppConfig.apiPrefix}',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      contentType: Headers.jsonContentType,
      headers: {if (token != null) 'Authorization': 'Bearer $token'},
    ),
  );
  dio.interceptors.add(
    InterceptorsWrapper(
      onError: (e, handler) {
        _onApiError(auth, Api.toApiException(e), e.requestOptions.path);
        handler.next(e);
      },
    ),
  );
  ref.onDispose(dio.close);
  return Api(dio);
});

/// Galat yang berlaku untuk seluruh aplikasi, bukan satu tombol saja.
void _onApiError(AuthController auth, ApiException e, String path) {
  final publicAuth =
      path.contains('/auth/login') || path.contains('/auth/register');
  // Token kedaluwarsa / dicabut: kembali ke layar masuk.
  if (e.status == 401 && !publicAuth) {
    unawaited(auth.signOut());
    return;
  }
  if (!publicAuth && isSuspendedError(e.status, e.code, e.message)) {
    auth.markSuspended(e.message);
    Toast.error('Akun rental ditangguhkan', e.message, 'tenant-suspended');
  }
  if (e.status == 402 &&
      (e.code == 'TRIAL_EXPIRED' || e.code == 'SUBSCRIPTION_EXPIRED')) {
    final trial = e.code == 'TRIAL_EXPIRED';
    auth.patchTenant({
      'access': trial ? 'trial_expired' : 'subscription_expired',
    });
    Toast.error(
      trial ? 'Masa coba berakhir' : 'Langganan habis',
      e.message,
      'tenant-expired',
    );
  }
  // Rental di cloud yang menyalin server lokal: hanya bisa dipantau.
  if (e.code == 'MIRROR_READ_ONLY') {
    auth.patchTenant({'sync_mode': 'mirror'});
    Toast.error('Mode pantau', e.message, 'mirror-read-only');
  }
}
