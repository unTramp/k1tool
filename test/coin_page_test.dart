import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/widgets/widgets.dart';

import 'support/fake_app.dart';

/// iPhone 15: tabs and the start of their content are on the first screen.
const _iphone15 = Size(393, 852);

void main() {
  testWidgets('coin tabs and their content fit the first screen',
      (tester) async {
    await pumpApp(tester, location: '/coin/etc', size: _iphone15);

    final tabs = tester.getRect(find.byType(SegmentedTabs));
    expect(tabs.bottom, lessThan(_iphone15.height * 0.6),
        reason: 'tabs at $tabs');

    // Rewards are visible right after the tap, without scrolling.
    await tester.tap(find.text('Rewards'));
    await tester.pumpAndSettle();
    final firstRow =
        find.bySemanticsLabel(RegExp(r'Luck 63%, 0\.00000073 ETC'));
    expect(firstRow, findsOneWidget);
    expect(tester.getRect(firstRow).top, lessThan(_iphone15.height));
    expect(tester.takeException(), isNull);
  });

  testWidgets('reward row opens details with the block number', (tester) async {
    await pumpApp(tester, location: '/coin/etc', size: _iphone15);
    await tester.tap(find.text('Rewards'));
    await tester.pumpAndSettle();

    // No block number in the row; it's in the details.
    expect(find.text('25430589'), findsNothing);
    await tester.tap(find.bySemanticsLabel(RegExp(r'Luck 63%')).first);
    await tester.pumpAndSettle();
    expect(find.text('Reward'), findsOneWidget);
    expect(find.text('25430589'), findsOneWidget);
    expect(find.text('Open block in explorer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no workers: empty state without zero hashrate', (tester) async {
    await pumpApp(tester, location: '/coin/etc', size: _iphone15);
    // «Workers» is also in the tab bar, so tap the tab inside the coin screen.
    await tester.tap(find.descendant(
        of: find.byType(SegmentedTabs), matching: find.text('Workers')));
    await tester.pumpAndSettle();
    expect(find.text('No active workers'), findsOneWidget);
    expect(find.textContaining('H/s'), findsNothing);
  });

  testWidgets('balance is the headline, immature is never negative',
      (tester) async {
    await pumpApp(tester, location: '/coin/etc', size: _iphone15);
    expect(find.bySemanticsLabel(RegExp(r'^Pending, 0\.02702 ETC, ≈ \$0\.25$')),
        findsOneWidget);
    expect(find.textContaining('-0.00039'), findsNothing);
    expect(find.text('0 ETC'), findsOneWidget);
    // Price: 2 decimal places.
    expect(find.text(r'ETC $9.09'), findsOneWidget);
  });
}
