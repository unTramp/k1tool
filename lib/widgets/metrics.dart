// Metrics: rows, grid, percent change, status.
// Presentational components: display only; inputs are ready-made
// strings and numbers, no mining logic.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/surfaces.dart';

/// A "label — value" row: value on the right, secondary text below it.
class MetricRow extends StatelessWidget {
  const MetricRow({
    super.key,
    required this.label,
    required this.value,
    this.subValue,
    this.valueColor,
    this.leading,
    this.subLabel,
    this.fitLabel = false,
  });

  final String label;

  /// Label is a number («#9876543210»): it scales down instead of clipping.
  final bool fitLabel;
  final String? subLabel;
  final String value;
  final String? subValue;
  final Color? valueColor;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.l, vertical: AppSpacing.m + 2),
      child: Row(
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: AppSpacing.m)
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                fitLabel
                    ? FitText(label,
                        style:
                            AppText.body.copyWith(color: palette.textPrimary))
                    : Text(label,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppText.body.copyWith(color: palette.textPrimary)),
                if (subLabel != null) ...[
                  const SizedBox(height: 2),
                  Text(subLabel!,
                      style: AppText.caption
                          .copyWith(color: palette.textTertiary)),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.m),
          // Value takes at most 40 % of the screen: a huge amount scales down,
          // while the label on the left («#9876543210», «22 min ago · Unconfirmed»)
          // stays readable.
          ConstrainedBox(
            constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FitText(value,
                    alignment: Alignment.centerRight,
                    style: AppText.bodyStrong
                        .copyWith(color: valueColor ?? palette.textPrimary)),
                if (subValue != null) ...[
                  const SizedBox(height: 2),
                  FitText(subValue!,
                      alignment: Alignment.centerRight,
                      style: AppText.caption
                          .copyWith(color: palette.textSecondary)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A label in a narrow column: wraps only between words, and a word
/// longer than the column scales down as a whole instead of breaking by letter
/// («Unconfirmed» at 320 pt — not «Unconfirme» + «d»).
class WordWrapText extends StatelessWidget {
  const WordWrapText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final words = text.split(' ').where((w) => w.isNotEmpty).toList();
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Wrap(
        // Width of a space in this font.
        spacing: (style.fontSize ?? 14) * 0.28,
        children: [
          for (final word in words) FitText(word, style: style),
        ],
      ),
    );
  }
}

/// Single-line text that scales down when space runs out instead of
/// wrapping or clipping: amounts, hashrates, counters. Digits of a number must
/// not spread across lines or disappear behind an ellipsis.
/// Width must be constrained by the parent (Expanded, Flexible, ConstrainedBox).
class FitText extends StatelessWidget {
  const FitText(
    this.text, {
    super.key,
    this.style,
    this.alignment = Alignment.centerLeft,
    this.textAlign,
  });

  final String text;

  /// Without a style, the parent's `DefaultTextStyle` is used.
  final TextStyle? style;
  final AlignmentGeometry alignment;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignment,
        child: Text(text,
            maxLines: 1, softWrap: false, textAlign: textAlign, style: style),
      );
}

/// Metric value for [MetricGrid].
class MetricTileData {
  const MetricTileData(
      {required this.label, required this.value, this.subValue});

  final String label;
  final String value;
  final String? subValue;
}

/// A 2×N metric grid on a single surface with thin inner dividers.
class MetricGrid extends StatelessWidget {
  const MetricGrid({super.key, required this.tiles});

  final List<MetricTileData> tiles;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final rows = <List<MetricTileData>>[
      for (var i = 0; i < tiles.length; i += 2)
        tiles.sublist(i, i + 2 > tiles.length ? tiles.length : i + 2),
    ];
    return AppSurface(
      child: Column(
        children: [
          for (var r = 0; r < rows.length; r++) ...[
            if (r > 0) const Divider(height: 0.5),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < 2; c++) ...[
                    if (c > 0)
                      VerticalDivider(width: 0.5, color: palette.hairline),
                    Expanded(
                      child: c < rows[r].length
                          ? MetricTile(data: rows[r][c])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class MetricTile extends StatelessWidget {
  const MetricTile({super.key, required this.data, this.large = false});

  final MetricTileData data;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.l, AppSpacing.l, AppSpacing.m, AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // «Unconfirmed» at 320 pt doesn't fit in a third of the row: the word
          // scales down instead of breaking in the middle.
          FitText(data.label,
              style: AppText.label.copyWith(color: palette.textSecondary)),
          const SizedBox(height: AppSpacing.s),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              data.value,
              style: (large ? AppText.primary : AppText.metric)
                  .copyWith(color: palette.textPrimary),
            ),
          ),
          if (data.subValue != null) ...[
            const SizedBox(height: 2),
            FitText(data.subValue!,
                style: AppText.caption.copyWith(color: palette.textTertiary)),
          ],
        ],
      ),
    );
  }
}

/// Progress toward a threshold: label and value on one row, a thin bar below
/// and an "X of Y" caption. The filled part uses the accent color.
class ProgressRow extends StatelessWidget {
  const ProgressRow({
    super.key,
    required this.label,
    required this.value,
    required this.progress,
    required this.caption,
  });

  final String label;
  final String value;

  /// 0…1.
  final double progress;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Semantics(
      label: '$label: $value. $caption',
      excludeSemantics: true,
      child: AppSurface(
        padding: const EdgeInsets.all(AppSpacing.l),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body.copyWith(color: palette.textPrimary)),
                ),
                const SizedBox(width: AppSpacing.s),
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(value,
                          maxLines: 1,
                          style: AppText.bodyStrong
                              .copyWith(color: palette.textPrimary)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.m),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: progress.clamp(0.0, 1.0)),
                duration: AppMotion.standard,
                builder: (context, value, _) => LinearProgressIndicator(
                  value: value,
                  minHeight: 4,
                  // Chart color: higher contrast against the background than accent.
                  color: palette.chartLine,
                  // The track is visible on surface in both themes.
                  backgroundColor: palette.elevated,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s),
            FitText(caption,
                style: AppText.caption.copyWith(color: palette.textSecondary)),
          ],
        ),
      ),
    );
  }
}

/// Percent change: colored text without a badge.
class ChangeBadge extends StatelessWidget {
  const ChangeBadge({super.key, required this.percent});

  final double percent;

  @override
  Widget build(BuildContext context) {
    final color = AppPalette.of(context).change(percent);
    // «+12345.67%» doesn't wrap onto two lines: scales down in a narrow cell.
    return FitText(
      formatPercent(percent),
      style: AppText.caption.copyWith(
        color: color,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class StatusDot extends StatelessWidget {
  const StatusDot({super.key, required this.color, this.size = 7});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// An amount whose fractional part is quieter than the integer part: «$1 782»
/// in the primary color, «.78» in secondary. Takes a ready string (`Money.format`,
/// `formatPrice`); «< $0.01» and amounts without a fraction are shown as is.
class MoneyText extends StatelessWidget {
  const MoneyText(this.text,
      {super.key, required this.style, this.fractionColor});

  final String text;
  final TextStyle style;

  /// Defaults to the secondary text color.
  final Color? fractionColor;

  /// Integer and fractional parts, or `null` if no split is needed.
  static (String, String)? split(String text) {
    if (text.startsWith('<')) return null;
    final dot = text.lastIndexOf('.');
    if (dot <= 0 || dot == text.length - 1) return null;
    final fraction = text.substring(dot + 1);
    if (!RegExp(r'^\d+$').hasMatch(fraction)) return null;
    return (text.substring(0, dot), text.substring(dot));
  }

  @override
  Widget build(BuildContext context) {
    final parts = split(text);
    if (parts == null) return Text(text, style: style);
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: parts.$1),
        TextSpan(
          text: parts.$2,
          style: TextStyle(
              color: fractionColor ?? AppPalette.of(context).textSecondary),
        ),
      ]),
      style: style,
    );
  }
}

/// A [MoneyText] that smoothly counts up to a new value when it changes.
/// The first display is not animated. Pass a currency change via `key`
/// so it doesn't "count" from rubles to dollars.
class AnimatedMoney extends StatelessWidget {
  const AnimatedMoney({
    super.key,
    required this.value,
    required this.format,
    required this.style,
    this.fractionColor,
  });

  final double value;
  final String Function(double value) format;
  final TextStyle style;

  /// See [MoneyText.fractionColor].
  final Color? fractionColor;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, current, _) => MoneyText(format(current),
          style: style, fractionColor: fractionColor),
    );
  }
}

/// Farm status at a glance: «● Аппараты 10/11» (Workers 10/11).
/// All online — green, some offline — orange, all offline — red:
/// via the dot and background color. No workers — a neutral badge with its
/// own text ([emptyLabel]), not «Аппараты 0», which looks just like a failure.
class WorkersBadge extends StatelessWidget {
  const WorkersBadge({
    super.key,
    required this.label,
    required this.online,
    required this.total,
    this.emptyLabel,
    this.semanticLabel,
    this.compact = false,
    this.onTap,
  });

  /// Tap action, e.g. a sheet with offline workers.
  final VoidCallback? onTap;

  /// «Аппараты» (Workers) in the user's language.
  final String label;
  final int online;
  final int total;

  /// Text for `total == 0` («Нет аппаратов»); otherwise «Аппараты 0» is shown.
  final String? emptyLabel;

  /// VoiceOver phrase («3 из 4 аппаратов онлайн»).
  final String? semanticLabel;

  /// Without the word «Аппараты»: «● 10/11» (narrow screens).
  final bool compact;

  static Color dotColor(AppPalette palette, int online, int total) {
    if (total <= 0) return palette.textTertiary;
    if (online >= total) return palette.positive;
    if (online == 0) return palette.negative;
    return palette.warning;
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final empty = total <= 0;
    final count = empty ? '0' : '$online/$total';
    final text = empty && emptyLabel != null
        ? emptyLabel!
        : compact
            ? count
            : '$label $count';
    final color = dotColor(palette, online, total);
    final radius = BorderRadius.circular(AppRadii.badge);
    return Semantics(
      label: semanticLabel ??
          (empty && emptyLabel != null ? emptyLabel! : '$label $count'),
      button: onTap != null,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              // Status color goes to the background: noticeable, while the text keeps
              // the primary color and stays readable in both themes.
              color: empty ? palette.surface2 : color.withValues(alpha: 0.14),
              borderRadius: radius,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StatusDot(color: color, size: 6),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(
                          color: empty
                              ? palette.textSecondary
                              : palette.textPrimary,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
