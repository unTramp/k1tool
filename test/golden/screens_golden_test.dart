// Screen screenshots for before/after design comparison.
// Run: flutter test --tags golden --update-goldens test/golden
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_app.dart';
import 'golden_harness.dart';

const _iphone15 = Size(393, 852);

void main() {
  setUpAll(() async {
    await loadRealFonts();
  });

  for (final theme in ['dark', 'light']) {
    for (final (name, location) in [
      ('portfolio', '/'),
      ('coin', '/coin/etc'),
      ('pool', '/pool'),
      ('settings', '/settings'),
      ('login', '/login'),
    ]) {
      testWidgets('$name-$theme', (tester) async {
        await pumpApp(
          tester,
          location: location,
          size: _iphone15,
          preferences: {'themeModeName': theme},
        );
        await tester.pump(const Duration(seconds: 2));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/$name-$theme.png'),
        );
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    }
  }
}
