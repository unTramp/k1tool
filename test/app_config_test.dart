import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/data/app_config_repository.dart';
import 'package:wallet/model/app_config.dart';

import 'support/fake_app.dart' show FakeConfigSource;

Map<String, dynamic> _json({
  int min = 200,
  int latest = 210,
  bool maintenance = false,
}) =>
    {
      'schema': 1,
      'ios': {
        'min_build': min,
        'latest_build': latest,
        'store_url': 'https://apps.apple.com/app/id6448659231',
      },
      'android': {
        'min_build': '150',
        'latest_build': '160',
        'store_url': 'https://play.google.com/store/apps/details?id=com.k1tool',
      },
      'maintenance': {
        'enabled': maintenance,
        'message': {'en': 'Back soon', 'ru': ''},
      },
      'update_message': {'en': '', 'ru': ''},
    };

void main() {
  group('AppConfig', () {
    test('parses the requested platform, numbers as strings too', () {
      final ios = AppConfig.fromJson(_json(), 'ios');
      final android = AppConfig.fromJson(_json(), 'android');

      expect(ios.minBuild, 200);
      expect(ios.latestBuild, 210);
      expect(ios.storeUrl, contains('id6448659231'));
      expect(android.minBuild, 150);
      expect(android.latestBuild, 160);
    });

    test('decide: force < min, soft < latest, ok otherwise', () {
      final config = AppConfig.fromJson(_json(min: 200, latest: 210), 'ios');

      expect(config.decide(199), UpdateStatus.forceUpdate);
      expect(config.decide(200), UpdateStatus.softUpdate);
      expect(config.decide(209), UpdateStatus.softUpdate);
      expect(config.decide(210), UpdateStatus.ok);
      expect(config.decide(300), UpdateStatus.ok);
    });

    test('maintenance wins over everything', () {
      final config =
          AppConfig.fromJson(_json(min: 999, maintenance: true), 'ios');
      expect(config.decide(1), UpdateStatus.maintenance);
    });

    test('empty or broken fields never block', () {
      expect(AppConfig.fromJson(const {}, 'ios').decide(1), UpdateStatus.ok);
      expect(
          AppConfig.fromJson({'ios': 'oops', 'maintenance': 'yes'}, 'ios')
              .decide(1),
          UpdateStatus.ok);
      expect(AppConfig.empty.decide(0), UpdateStatus.ok);
    });

    test('localized text: language, then English, empty means built-in', () {
      final config = AppConfig.fromJson(_json(maintenance: true), 'ios');
      expect(AppConfig.localized(config.maintenanceMessage, 'ru'), 'Back soon');
      expect(AppConfig.localized(config.updateMessage, 'en'), isNull);
    });
  });

  group('AppConfigRepository', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    AppConfigRepository repo(FakeConfigSource source) => AppConfigRepository(
        source: source, preferences: prefs, platform: 'ios');

    test('offline without cache → empty config (fail open)', () async {
      final config = await repo(FakeConfigSource()).fetch();
      expect(config.decide(1), UpdateStatus.ok);
    });

    test('offline with cache → last good config still applies', () async {
      final source = FakeConfigSource(_json(min: 300));
      await repo(source).fetch();

      source.json = null; // network is gone
      final config = await repo(source).fetch();

      expect(config.decide(200), UpdateStatus.forceUpdate);
    });
  });
}
