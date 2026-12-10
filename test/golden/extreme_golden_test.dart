// Screenshots of screens with extreme values (test/support/extreme_values.dart):
// the narrowest iPhone, rubles, a tall screen — the whole feed is visible.
// Run: flutter test --tags golden --run-skipped --update-goldens test/golden
@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/widgets/controls.dart';

import '../support/extreme_values.dart';
import '../support/fake_app.dart';
import 'golden_harness.dart';

const _tall = Size(320, 2400);

void main() {
  setUpAll(() async {
    await loadRealFonts();
  });

  for (final currency in ['usd', 'rub']) {
    for (final (name, location, tab) in [
      ('portfolio', '/', null),
      ('portfolio-balance', '/', null),
      ('coin', '/coin/${Extreme.bigPoolId}', null),
      ('coin-workers', '/coin/${Extreme.bigPoolId}', 'Workers'),
      ('coin-rewards', '/coin/${Extreme.bigPoolId}', 'Rewards'),
      ('coin-tiny', '/coin/${Extreme.tinyPoolId}', null),
      ('pool', '/pool', null),
      ('devices', '/workers', null),
      ('settings', '/settings', null),
    ]) {
      testWidgets('extreme-$name-$currency', (tester) async {
        await pumpApp(
          tester,
          location: location,
          size: _tall,
          repository:
              ExtremeRepository(balanceHeadline: name == 'portfolio-balance'),
          preferences: {'themeModeName': 'dark', 'currency': currency},
        );
        if (tab != null) {
          await tester.tap(find.descendant(
              of: find.byType(SegmentedTabs),
              matching: find.byWidgetPredicate(
                  (w) => w is Text && (w.data ?? '').startsWith(tab))));
          await tester.pumpAndSettle();
        }
        for (final section in ['About the pool', 'Network']) {
          if (find.text(section).evaluate().isNotEmpty) {
            await tester.tap(find.text(section));
            await tester.pumpAndSettle();
          }
        }
        await tester.pump(const Duration(seconds: 2));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/extreme-$name-$currency.png'),
        );
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
    }
  }
}
