import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'device_info_service.g.dart';

/// Identitas TV untuk pendaftaran: model & versi aplikasi.
class DeviceInfoService {
  String? _model;
  String? _version;

  Future<String> model() async {
    if (_model != null) return _model!;
    try {
      final info = await DeviceInfoPlugin().androidInfo;
      final brand = info.manufacturer.trim();
      final model = info.model.trim();
      _model = model.toLowerCase().startsWith(brand.toLowerCase())
          ? model
          : '$brand $model'.trim();
    } on Object {
      _model = 'Android TV';
    }
    return _model!;
  }

  Future<String> appVersion() async {
    if (_version != null) return _version!;
    try {
      final info = await PackageInfo.fromPlatform();
      _version = '${info.version}+${info.buildNumber}';
    } on Object {
      _version = '0.0.0';
    }
    return _version!;
  }
}

@Riverpod(keepAlive: true)
DeviceInfoService deviceInfoService(Ref ref) => DeviceInfoService();
