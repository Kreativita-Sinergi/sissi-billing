import 'package:dio/dio.dart';
import 'package:retrofit/retrofit.dart';
import 'package:sissi_billing_pc/core/network/api_response.dart';
import 'package:sissi_billing_pc/features/device/models/device_api_models.dart';
import 'package:sissi_billing_pc/features/device/models/device_state.dart';

part 'device_api.g.dart';

/// Endpoint perangkat (sama dengan TV). Header `X-Device-Token` dipasang
/// oleh interceptor.
@RestApi()
abstract class DeviceApi {
  factory DeviceApi(Dio dio, {String? baseUrl}) = _DeviceApi;

  @POST('/device/register')
  Future<ApiResponse<RegisterResult>> register(@Body() RegisterRequest body);

  @GET('/device/state')
  Future<ApiResponse<DeviceState>> state();

  @POST('/device/call')
  Future<ApiResponse<DeviceCall>> sendCall(@Body() CallRequest body);

  @PUT('/device/specs')
  Future<void> reportSpecs(@Body() PcSpecs body);
}
