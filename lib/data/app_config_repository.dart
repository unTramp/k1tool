import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/core/api.dart';
import 'package:wallet/core/error_reporter.dart';
import 'package:wallet/model/app_config.dart';

/// Remote config source (replaced in tests).
abstract class AppConfigSource {
  /// Raw config JSON; throws if it couldn't be loaded.
  Future<Map<String, dynamic>> load();
}

class RemoteAppConfigSource implements AppConfigSource {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 5),
    receiveTimeout: const Duration(seconds: 5),
    headers: {'Cache-Control': 'no-cache'},
    responseType: ResponseType.plain,
  ));

  @override
  Future<Map<String, dynamic>> load() async {
    final response = await _dio.get<String>(appConfigUrl);
    return jsonDecode(response.data ?? '') as Map<String, dynamic>;
  }
}

/// Config with a cache: offline, the last successful one is used, so
/// a mandatory update holds even offline. No network and no cache —
/// [AppConfig.empty]: a hosting outage blocks no one.
class AppConfigRepository {
  AppConfigRepository({
    required AppConfigSource source,
    required SharedPreferences preferences,
    required this.platform,
  })  : _source = source,
        _preferences = preferences;

  static const _cacheKey = 'appConfigJson';

  final AppConfigSource _source;
  final SharedPreferences _preferences;

  /// `ios` or `android`.
  final String platform;

  Future<AppConfig> fetch() async {
    try {
      final json = await _source.load();
      final config = AppConfig.fromJson(json, platform);
      await _preferences.setString(_cacheKey, jsonEncode(json));
      return config;
    } catch (e, stack) {
      ErrorReporter.report(e, stack, area: 'config');
      return cached();
    }
  }

  AppConfig cached() {
    final raw = _preferences.getString(_cacheKey);
    if (raw == null) return AppConfig.empty;
    try {
      return AppConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>, platform);
    } catch (_) {
      return AppConfig.empty;
    }
  }
}
