import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:sissi_billing_tv/core/network/api_response.dart';
import 'package:sissi_billing_tv/features/device/models/device_api_models.dart';
import 'package:sissi_billing_tv/features/device/models/device_state.dart';
import 'package:sissi_billing_tv/features/tv_control/models/tv_control.dart';

part 'device_api.g.dart';

/// Endpoint perangkat TV. Header `X-Device-Token` dipasang oleh interceptor.
@RestApi()
abstract class DeviceApi {
  factory DeviceApi(Dio dio, {String? baseUrl}) = _DeviceApi;

  @POST('/device/register')
  Future<ApiResponse<RegisterResult>> register(@Body() RegisterRequest body);

  @GET('/device/state')
  Future<ApiResponse<DeviceState>> state();

  @POST('/device/call')
  Future<ApiResponse<DeviceCall>> sendCall(@Body() CallRequest body);

  @PUT('/device/inputs')
  Future<void> reportInputs(@Body() InputsRequest body);

  /// Gambar background upload rental (byte mentah).
  @GET('/device/tv-background')
  @DioResponseType(ResponseType.bytes)
  Future<List<int>> tvBackground(@Query('v') int version);

  @PUT('/device/tv-control/result')
  Future<void> reportTvControl(@Body() TvControlResult body);
}
