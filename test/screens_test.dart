import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wallet/core/links.dart';
import 'package:wallet/review/review_service.dart';
import 'package:wallet/settings/settings_page.dart';
import 'package:wallet/widgets/app_shell.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/charts.dart';
import 'package:wallet/widgets/controls.dart';
import 'package:wallet/widgets/instagram_glyph.dart';

import 'support/fake_app.dart';

/// Instead of App Store / Google Play: a store-page open counter.
class _StoreSpy implements ReviewRequester {
  int storeOpens = 0;
  int requests = 0;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> requestReview() async => requests++;

  @override
  Future<void> openStoreListing() async => storeOpens++;
}

/// Narrow and wide iPhones: 1st-gen SE, SE/mini, 15, 15 Pro Max.
const _widths = [320.0, 375.0, 390.0, 430.0];

/// The hero card sparkline must not overlap the balance amount
/// (large AppText.hero text).
void _expectSparklineClearOfBalance(WidgetTester tester) {
  final spark = tester.getRect(find.byType(Sparkline).first);
  final amount = tester.getRect(find.byWidgetPredicate((w) =>
      w is Text && w.style?.fontSize == AppText.hero.fontSize));
  expect(amount.right <= spark.left, isTrue,
      reason: 'balance $amount overlaps sparkline $spark');
}

void main() {
  for (final width in _widths) {
    final size = Size(width, 780);

    testWidgets('portfolio renders at ${width.toInt()}pt', (tester) async {
      await pumpApp(tester, location: '/', size: size);

      expect(find.text('ETC'), findsOneWidget);
      expect(find.text('KAS'), findsOneWidget);
      expect(find.byType(AppShell), findsOneWidget);
      _expectSparklineClearOfBalance(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('coin tabs switch content at ${width.toInt()}pt',
        (tester) async {
      await pumpApp(tester, location: '/coin/etc', size: size);
      expect(find.text('Ethereum Classic'), findsOneWidget);

      // Workers: the fixture has none, so it's the empty state.
      // «Workers» is also in the tab bar, so tap the coin screen segment.
      await tester.tap(find.descendant(
          of: find.byType(SegmentedTabs), matching: find.text('Workers')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('No active workers'), 300);

      // Rewards: a table with blocks.
      await tester.scrollUntilVisible(find.text('Rewards'), -300);
      await tester.tap(find.text('Rewards'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Show more'), 300);
      expect(tester.takeException(), isNull);
    });

    testWidgets('pool tab renders at ${width.toInt()}pt', (tester) async {
      await pumpApp(tester, location: '/pool', size: size);

      // Two lists on screen: coin selector and main list; scroll the main one.
      final content = find
          .descendant(
              of: find.byType(RefreshIndicator),
              matching: find.byType(Scrollable))
          .first;
      // Payout type and fee are in the subtitle under the title.
      expect(find.textContaining('PPLNS'), findsOneWidget);
      expect(find.text('Your hashrate'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Last 50 blocks'), 300,
          scrollable: content);
      await tester.scrollUntilVisible(find.text('Recent blocks'), 300,
          scrollable: content);

      // «О пуле» and «Сеть» are collapsed until opened.
      expect(find.text('Blocks found'), findsNothing);
      expect(find.text('Block time'), findsNothing);
      for (final (section, row) in [
        ('About the pool', 'Blocks found'),
        ('Network', 'Block time'),
      ]) {
        await tester.scrollUntilVisible(find.text(section), 300,
            scrollable: content);
        // scrollUntilVisible stops once the edge is visible; scroll a bit more
        // so the tap lands on the header.
        await tester.ensureVisible(find.text(section));
        await tester.pumpAndSettle();
        await tester.tap(find.text(section));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text(row), 300,
            scrollable: content);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings renders at ${width.toInt()}pt', (tester) async {
      await pumpApp(tester, location: '/settings', size: size);

      expect(find.text('KrTest'), findsOneWidget);
      expect(find.text('USD'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Rate the app'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Rate the app'), findsOneWidget);
      // «О разработчике» section: text, Instagram with handle and checkmark.
      await tester.scrollUntilVisible(find.text('Instagram'), 200,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('About the developer'), findsOneWidget);
      expect(find.textContaining('Happy mining, friends!'), findsOneWidget);
      expect(find.text('@dorofeev.music'), findsOneWidget);
      expect(find.byType(VerifiedBadge), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  test('Instagram link points at the developer profile', () {
    expect(AppLinks.instagramUrl.toString(),
        'https://www.instagram.com/dorofeev.music/');
  });

  testWidgets('settings tab shows a dot until it is opened', (tester) async {
    await pumpApp(tester, location: '/');
    expect(find.bySemanticsLabel('Settings, new'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Settings, new'), findsNothing);
    // The tab label no longer has «new» (the second match is the screen title).
    expect(find.bySemanticsLabel('Settings'), findsWidgets);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('settingsVisitedAboutDeveloper'), isTrue);

    // After a restart, the dot doesn't come back.
    await pumpApp(tester,
        location: '/', preferences: {'settingsVisitedAboutDeveloper': true});
    expect(find.bySemanticsLabel('Settings, new'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long values do not break layout at 320pt', (tester) async {
    await pumpApp(tester,
        location: '/', size: const Size(320, 780), longValues: true);
    _expectSparklineClearOfBalance(tester);
    expect(tester.takeException(), isNull);

    await pumpApp(tester,
        location: '/coin/kaspa', size: const Size(320, 780), longValues: true);
    expect(find.textContaining('1 234 567'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('theme and currency are chosen in bottom sheets', (tester) async {
    await pumpApp(tester, location: '/settings');

    await tester.tap(find.text('Theme'));
    await tester.pumpAndSettle();
    // The row and the sheet title share the same name.
    expect(find.text('Theme'), findsNWidgets(2));
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(find.text('Light'), findsOneWidget);

    await tester.tap(find.text('Currency'));
    await tester.pumpAndSettle();
    expect(find.text('Russian ruble'), findsOneWidget);
    // Search by currency name.
    await tester.enterText(find.byType(TextField), 'turkish');
    await tester.pumpAndSettle();
    expect(find.text('TRY'), findsOneWidget);
    expect(find.text('RUB'), findsNothing);
    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('RUB'));
    await tester.pumpAndSettle();
    expect(find.text('RUB'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('rate the app opens the store page, no questions asked',
      (tester) async {
    final spy = _StoreSpy();
    rateAppRequester = spy;
    addTearDown(() => rateAppRequester = const PlatformReviewRequester());
    await pumpApp(tester, location: '/settings');

    await tester.scrollUntilVisible(find.text('Rate the app'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Rate the app'));
    await tester.pumpAndSettle();
    expect(spy.storeOpens, 1);
    // Neither a custom dialog nor the system rating prompt.
    expect(spy.requests, 0);
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('logout asks for confirmation', (tester) async {
    await pumpApp(tester, location: '/settings');

    expect(find.byTooltip('Copy address'), findsOneWidget);

    // The sign-out row is at the bottom, below «Поддержка» and «О разработчике»;
    // the lazy list builds it only when scrolled to.
    await tester.scrollUntilVisible(find.text('Log out'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsNothing);
    // Cancel: we stay in settings, the address is intact (it scrolled up past
    // the edge of the lazy list, so we check it via the portfolio cubit).
    expect(find.text('Log out'), findsOneWidget);
    expect(
        tester
            .element(find.byType(SettingsPage))
            .read<PortfolioBloc>()
            .state
            .walletId,
        'KrTest');

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out').last);
    await tester.pumpAndSettle();
    expect(find.text('Wallet address', skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
