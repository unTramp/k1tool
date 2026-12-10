import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_app.dart';

Map<String, dynamic> _config({
  int min = 0,
  int latest = 0,
  bool maintenance = false,
}) =>
    {
      'ios': {
        'min_build': min,
        'latest_build': latest,
        'store_url': 'https://apps.apple.com/app/id6448659231',
      },
      'maintenance': {'enabled': maintenance},
    };

void main() {
  // Build number in tests is 200 (see remoteConfigCubit in support/fake_app.dart).

  testWidgets('force update blocks Portfolio', (tester) async {
    await pumpApp(tester, location: '/', remoteConfig: _config(min: 201));

    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
    expect(find.text('ETC'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('force update blocks sign-in too', (tester) async {
    await pumpApp(tester, location: '/login', remoteConfig: _config(min: 201));

    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('Try demo mode'), findsNothing);
  });

  testWidgets('maintenance screen with retry', (tester) async {
    await pumpApp(tester, location: '/', remoteConfig: _config(maintenance: true));

    expect(find.text('Under maintenance'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('soft update banner can be dismissed for that version',
      (tester) async {
    await pumpApp(tester, location: '/', remoteConfig: _config(latest: 201));

    expect(find.text('A new version is available'), findsOneWidget);
    expect(find.text('Total balance'), findsOneWidget); // the app works

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('A new version is available'), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('dismissedUpdateBuild'), 201);
  });

  testWidgets('no config and no network: app works', (tester) async {
    await pumpApp(tester, location: '/');

    expect(find.text('ETC'), findsOneWidget);
    expect(find.text('Update required'), findsNothing);
    expect(find.text('A new version is available'), findsNothing);
  });

  Map<String, dynamic> withPromo([Map<String, dynamic> base = const {}]) => {
        ...base,
        'promo': {
          'id': 'promo-1',
          'enabled': true,
          'title': {'en': 'Antminer KS5 sale'},
          'text': {'en': '-10% with code K1'},
          'url': 'https://ru.k1pool.com',
          'image_url': 'https://example.com/ks5.png',
          'erid': 'TEST',
        },
      };

  testWidgets('promo banner on Portfolio, dismissed per campaign id',
      (tester) async {
    await pumpApp(tester, location: '/', remoteConfig: withPromo());

    expect(find.text('Antminer KS5 sale'), findsOneWidget);
    expect(find.text('Ad · erid: TEST'), findsOneWidget);
    expect(find.text('Learn more ›'), findsOneWidget);
    expect(find.text('Total balance'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Antminer KS5 sale'), findsNothing);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('dismissedPromoIds'), ['promo-1']);
  });

  testWidgets('promo and update banners together fit at 320pt',
      (tester) async {
    await pumpApp(tester,
        location: '/',
        size: const Size(320, 700),
        remoteConfig: withPromo(_config(latest: 201)));

    expect(find.text('A new version is available'), findsOneWidget);
    expect(find.text('Antminer KS5 sale'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
