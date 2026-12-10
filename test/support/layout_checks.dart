import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A number, amount or hashrate without words: «\$1 234», «-₽5», «< \$0.01», «12345%»,
/// «998/1000», «1185 EH/s», «9 876.54 KAS». Labels like «1 hour» aren't numbers.
bool _isNumber(String text) {
  final core =
      text.trim().replaceAll(RegExp(r'\s?([KMGTPE]?H/s|[A-Z]{1,10})$'), '');
  return RegExp(r'\d').hasMatch(core) &&
      !RegExp(r'[A-Za-zА-Яа-яЁё]').hasMatch(core);
}

/// A number with thousands separators and a fraction: «824 660 626 346.05».
final _numberRun = RegExp(r'\d[\d .,\u00A0\u202F]*\d');

/// On-screen texts that didn't fit their box: clipped without an ellipsis
/// or overflowing the edge, plus numbers split by a line break. Numbers must not lose digits even with an ellipsis —
/// they need wrapping or font scaling instead.
List<String> clippedTexts(WidgetTester tester) {
  final problems = <String>[];
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject;
    if (paragraph is! RenderParagraph ||
        !paragraph.attached ||
        !paragraph.hasSize ||
        paragraph.debugNeedsLayout) {
      continue;
    }
    final text = paragraph.text.toPlainText();
    if (text.trim().isEmpty) continue;
    // Line break in the middle of a number: «₽824 660 6» / «26 346».
    if (paragraph.softWrap &&
        paragraph.getMaxIntrinsicWidth(double.infinity) >
            paragraph.size.width + 0.5) {
      for (final match in _numberRun.allMatches(text)) {
        final lines = paragraph
            .getBoxesForSelection(
                TextSelection(baseOffset: match.start, extentOffset: match.end))
            .map((box) => box.top.round())
            .toSet();
        if (lines.length > 1) {
          problems.add('number split across lines: "${match[0]}" in "$text"');
        }
      }
    }
    final tooWide = !paragraph.softWrap &&
        paragraph.getMaxIntrinsicWidth(double.infinity) >
            paragraph.size.width + 0.5;
    if (!tooWide && !paragraph.didExceedMaxLines) continue;
    final ellipsized = paragraph.overflow == TextOverflow.ellipsis ||
        paragraph.overflow == TextOverflow.fade;
    if (!ellipsized) {
      problems.add('clipped (${paragraph.overflow.name}): "$text"');
    } else if (_isNumber(text)) {
      problems.add('number cut with ellipsis: "$text"');
    }
  }
  return problems;
}

/// No overflows and no clipped text.
void expectCleanLayout(WidgetTester tester, [String where = '']) {
  final error = tester.takeException();
  expect(error, isNull, reason: '$where: $error');
  final clipped = clippedTexts(tester);
  expect(clipped, isEmpty, reason: '$where: ${clipped.join('\n')}');
}

/// Scrolls [scrollable] down to the end (at most [maxPages] screens) and
/// checks the layout at every step: lazy lists only build rows
/// when they're shown.
Future<void> scrollThrough(WidgetTester tester, Finder scrollable,
    {String where = '', int maxPages = 12}) async {
  expectCleanLayout(tester, where);
  for (var page = 0; page < maxPages; page++) {
    final position = tester.state<ScrollableState>(scrollable).position;
    if (position.pixels >= position.maxScrollExtent) break;
    position.jumpTo((position.pixels + position.viewportDimension * 0.8)
        .clamp(0, position.maxScrollExtent));
    await tester.pumpAndSettle();
    expectCleanLayout(tester, '$where, page ${page + 1}');
  }
}

/// The screen's main vertical list — the largest visible one.
Finder mainScrollable(WidgetTester tester) {
  Element? best;
  var bestArea = 0.0;
  for (final element in find.byType(Scrollable).evaluate()) {
    final state = (element as StatefulElement).state as ScrollableState;
    if (state.position.axis != Axis.vertical) continue;
    final box = element.renderObject as RenderBox?;
    if (box == null || !box.hasSize) continue;
    final area = box.size.width * box.size.height;
    if (area > bestArea) {
      bestArea = area;
      best = element;
    }
  }
  return find.byElementPredicate((e) => identical(e, best));
}
