// Guards business values during a redesign: every number the screens showed
// before the UI changes must still be on screen after them.
//
// The first run (no file) writes test/regression/values_before.json.
// Subsequent runs compare: every "old" number must be present.
// Labels, order and widget breakdown may change; only numeric tokens
// like «$0.24», «0.026630», «-4.33%», «21.407» are compared.
import 'dart:convert';
import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_app.dart';

final _snapshotFile = File('test/regression/values_before.json');

/// A number with optional sign, currency and percent.
final _numberToken = RegExp(r'[-+]?[$₽€¥£]?\d[\d .,]*\d%?|[-+]?[$₽€¥£]?\d%?');

/// Relative time («5 min ago») depends on the current moment: not compared.
final _relativeTime = RegExp(r'ago|just now|назад|только что');

Set<String> _collectNumbers(WidgetTester tester) {
  final tokens = <String>{};
  void addText(String? text) {
    if (text == null || _relativeTime.hasMatch(text)) return;
    tokens.addAll(_numberToken.allMatches(text).map((m) => m.group(0)!));
  }

  // Chart axis labels are layout dates, not business values:
  // their set changes along with the label step.
  final axisLabels = find
      .descendant(of: find.byType(BarChart), matching: find.byType(Text))
      .evaluate()
      .toSet();
  for (final element in find.byType(Text).evaluate()) {
    if (axisLabels.contains(element)) continue;
    final widget = element.widget as Text;
    addText(widget.data ?? widget.textSpan?.toPlainText());
  }
  for (final element in find.byType(RichText).evaluate()) {
    addText((element.widget as RichText).text.toPlainText());
  }
  return tokens;
}

Future<void> _tapText(WidgetTester tester, Pattern text) async {
  final finder = find.textContaining(text).first;
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// A tall screen so lazy lists build all rows.
const _tall = Size(430, 6000);

void main() {
  testWidgets('business values are unchanged by UI changes', (tester) async {
    final screens = <String, Set<String>>{};

    await pumpApp(tester, location: '/', size: _tall);
    screens['portfolio'] = _collectNumbers(tester);

    for (final coin in ['etc', 'kaspa']) {
      await pumpApp(tester, location: '/coin/$coin', size: _tall);
      screens['coin-$coin-earnings'] = _collectNumbers(tester);

      await _tapText(tester, 'Workers');
      screens['coin-$coin-workers'] = _collectNumbers(tester);

      await _tapText(tester, 'Rewards');
      while (find.text('Show more').evaluate().isNotEmpty) {
        await _tapText(tester, 'Show more');
      }
      screens['coin-$coin-rewards'] = _collectNumbers(tester);
    }

    await pumpApp(tester, location: '/pool', size: _tall);
    // «О пуле» and «Сеть» are collapsed by default, so expand them.
    await _tapText(tester, 'About the pool');
    await _tapText(tester, 'Network');
    screens['pool'] = _collectNumbers(tester);

    await pumpApp(tester, location: '/settings', size: _tall);
    screens['settings'] = _collectNumbers(tester);

    if (!_snapshotFile.existsSync()) {
      _snapshotFile.writeAsStringSync(const JsonEncoder.withIndent('  ')
          .convert({for (final e in screens.entries) e.key: e.value.toList()..sort()}));
      markTestSkipped('Snapshot written to ${_snapshotFile.path}');
      return;
    }

    final before = (jsonDecode(_snapshotFile.readAsStringSync()) as Map)
        .map((k, v) => MapEntry(k as String, (v as List).cast<String>().toSet()));
    final missing = <String, Set<String>>{
      for (final entry in before.entries)
        if (entry.value.difference(screens[entry.key] ?? {}).isNotEmpty)
          entry.key: entry.value.difference(screens[entry.key] ?? {}),
    };
    expect(missing, isEmpty,
        reason: 'Values shown before the redesign are missing now');
  });
}
