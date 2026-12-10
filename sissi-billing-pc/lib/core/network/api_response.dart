import 'package:json_annotation/json_annotation.dart';

part 'api_response.g.dart';

/// Amplop semua respons server: `{status, message, data}`.
@JsonSerializable(genericArgumentFactories: true, createToJson: false)
class ApiResponse<T> {
  const ApiResponse({required this.status, this.message = '', this.data});

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object? json) fromJsonT,
  ) => _$ApiResponseFromJson(json, fromJsonT);

  final bool status;
  final String message;
  final T? data;
}
