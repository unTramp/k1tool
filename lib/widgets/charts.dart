import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:wallet/core/format.dart';
import 'package:wallet/l10n/gen/app_localizations.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/metrics.dart';

final _dayFormat = DateFormat('dd.MM');
final _timeFormat = DateFormat('dd.MM HH:mm');
final _hourFormat = DateFormat('HH:mm');

/// Chart point: time and value.
typedef ChartPoint = ({DateTime time, double value});

/// Completed days only, excluding today (UTC, matching `rewardsChart` keys).
/// Today is partial, and because of it the sparkline trend always
/// "drops off" at the end. The values themselves are unchanged.
List<ChartPoint> completedDays(List<ChartPoint> points, {DateTime? now}) {
  final utc = (now ?? DateTime.now()).toUtc();
  final today = DateTime.utc(utc.year, utc.month, utc.day);
  return [
    for (final p in points)
      if (p.time.isBefore(today)) p
  ];
}

/// Moving average over [window] points (centered; the window is shorter
/// near the edges). Sparkline cosmetics only: daily income is noisy, and
/// the line turns into an "ECG trace". Detailed charts and numbers stay raw.
List<ChartPoint> smoothed(List<ChartPoint> points, {int window = 3}) {
  if (points.length < 3 || window < 2) return points;
  final half = window ~/ 2;
  return [
    for (var i = 0; i < points.length; i++)
      (time: points[i].time, value: _windowAverage(points, i - half, i + half)),
  ];
}

double _windowAverage(List<ChartPoint> points, int from, int to) {
  final a = from.clamp(0, points.length - 1);
  final b = to.clamp(0, points.length - 1);
  var sum = 0.0;
  for (var j = a; j <= b; j++) {
    sum += points[j].value;
  }
  return sum / (b - a + 1);
}

double _maxOf(List<ChartPoint> points) =>
    points.fold(0.0, (max, p) => p.value > max ? p.value : max);

double _minOf(List<ChartPoint> points) =>
    points.fold(double.infinity, (min, p) => p.value < min ? p.value : min);

/// Change from the first point to the last, in percent. `null` if there is
/// nothing to compare against (fewer than two points or a zero start).
double? percentChange(List<ChartPoint> points) {
  if (points.length < 2) return null;
  final first = points.first.value;
  if (first == 0) return null;
  return (points.last.value - first) / first.abs() * 100;
}

/// Chart period from the data: «05.11–09.11», or within a single day,
/// «08:00–14:00».
String chartPeriod(List<ChartPoint> points) {
  if (points.isEmpty) return '';
  final from = points.first.time;
  final to = points.last.time;
  final format = _spansDays(points) ? _dayFormat : _hourFormat;
  return '${format.format(from)}–${format.format(to)}';
}

/// X-axis date labels: days, if the chart spans more than a day and a half.
bool _spansDays(List<ChartPoint> points) =>
    points.last.time.difference(points.first.time) > const Duration(hours: 36);

AppLocalizations _loc(BuildContext context) =>
    AppLocalizations.of(context) ?? lookupAppLocalizations(const Locale('en'));

/// Chart summary for VoiceOver: period, minimum, maximum, change.
/// Without [formatValue], only the change (a sparkline has no units).
String chartSummary(
  AppLocalizations loc,
  List<ChartPoint> points, {
  String Function(double value)? formatValue,
  String? period,
  List<ChartPoint>? trend,
}) {
  if (points.isEmpty) return '';
  final change = percentChange(trend ?? points);
  final changeText = change == null ? '—' : formatPercent(change);
  final periodText = period ?? chartPeriod(points);
  if (formatValue == null) {
    return loc.chart_summary_change(periodText, changeText);
  }
  return loc.chart_summary(periodText, _oneLine(formatValue(_minOf(points))),
      _oneLine(formatValue(_maxOf(points))), changeText);
}

/// `formatValue` for income is two-line (coins and money); in the label
/// and the summary the lines are joined with a dot.
String _oneLine(String text) => text.replaceAll('\n', ' · ');

TextStyle _readoutStyle(AppPalette palette) => AppText.caption
    .copyWith(color: palette.textPrimary, fontWeight: FontWeight.w600);

/// Scrub: which point the finger has selected. Each new point gives a light
/// "tick", like a picker wheel.
mixin _Scrub<T extends StatefulWidget> on State<T> {
  int? selected;

  void select(int? index) {
    if (index == selected) return;
    if (index != null) HapticFeedback.selectionClick();
    setState(() => selected = index);
  }

  /// Scrub gestures over the chart: horizontal drag and long press
  /// with drag. Our horizontal gesture wins over vertical page
  /// scrolling and tab swiping.
  Widget scrubbable({
    required Widget child,
    required int? Function(double dx) indexAt,
  }) =>
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (d) => select(indexAt(d.localPosition.dx)),
        onHorizontalDragUpdate: (d) => select(indexAt(d.localPosition.dx)),
        onHorizontalDragEnd: (_) => select(null),
        onHorizontalDragCancel: () => select(null),
        onLongPressStart: (d) => select(indexAt(d.localPosition.dx)),
        onLongPressMoveUpdate: (d) => select(indexAt(d.localPosition.dx)),
        onLongPressEnd: (_) => select(null),
        onLongPressCancel: () => select(null),
        child: child,
      );
}

/// Value under the finger: a badge at the chart's top edge, above the point.
class _Readout extends StatelessWidget {
  const _Readout({required this.fraction, required this.text});

  /// Horizontal position of the point, 0…1.
  final double fraction;
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return IgnorePointer(
      child: Align(
        alignment: Alignment(fraction * 2 - 1, -1),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s, vertical: AppSpacing.xs),
          decoration: BoxDecoration(
            color: palette.elevated,
            borderRadius: BorderRadius.circular(AppRadii.badge),
          ),
          // A long value («₽103 033 065 675») scales down instead of
          // wrapping mid-number.
          child: FitText(text, style: _readoutStyle(palette)),
        ),
      ),
    );
  }
}

/// Axis-less line, for the portfolio header and the coin screen.
///
/// [fill] is the area under the line, [caption] a small period label under
/// the chart («30 дн.»), [formatValue] the units for the VoiceOver summary.
class Sparkline extends StatelessWidget {
  const Sparkline({
    super.key,
    required this.points,
    this.height = 56,
    this.fill = false,
    this.caption,
    this.formatValue,
  });

  final List<ChartPoint> points;
  final double height;
  final bool fill;
  final String? caption;
  final String Function(double value)? formatValue;

  static const _captionHeight = 14.0;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) return SizedBox(height: height);
    final palette = AppPalette.of(context);
    final line = smoothed(points);
    final color = palette.chartLine;
    final summary = chartSummary(_loc(context), points,
        formatValue: formatValue, period: caption, trend: line);

    final chart = LineChart(
      duration: AppMotion.standard,
      LineChartData(
        gridData: const FlGridData(show: false),
        titlesData: const FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        lineTouchData: const LineTouchData(enabled: false),
        minY: 0,
        lineBarsData: [
          LineChartBarData(
            spots: [
              for (var i = 0; i < line.length; i++)
                FlSpot(i.toDouble(), line[i].value),
            ],
            isCurved: true,
            preventCurveOverShooting: true,
            color: color,
            barWidth: 2,
            // A dot on the last value, "where we are now": with a halo
            // so it reads even at a small size.
            dotData: FlDotData(
              checkToShowDot: (spot, bar) => spot.x == line.length - 1,
              getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                radius: 3.5,
                color: color,
                strokeWidth: 3,
                strokeColor: color.withValues(alpha: 0.3),
              ),
            ),
            // Fill is optional: the sparkline is secondary, so it's fainter
            // than in the detailed charts and fades out toward the bottom.
            belowBarData: BarAreaData(
              show: fill,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: 0.22),
                  color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return Semantics(
      container: true,
      label: summary,
      child: ExcludeSemantics(
        child: SizedBox(
          height: height,
          child: caption == null
              ? chart
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(child: chart),
                    SizedBox(
                      height: _captionHeight,
                      child: Text(
                        caption!,
                        maxLines: 1,
                        style: AppText.micro
                            .copyWith(color: palette.textTertiary, height: 1.2),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Whether day [index] of [count] gets a label under the bars: the last one
/// and every seventh going back from it. Counting from the end, not the start:
/// otherwise, with 30 days, the labels for day 28 and the last day collide.
/// For short periods (up to 7 days), every other day from the end is labeled.
bool isDailyLabel(int index, int count) {
  if (index < 0 || index >= count) return false;
  final step = count <= 7 ? 2 : 7;
  return (count - 1 - index) % step == 0;
}

/// Width of [text] in [style], accounting for text scaling.
double _textWidth(String text, TextStyle style, TextScaler scaler) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// Bar width: half the step, but within 3–16 pt, so 30 days
/// stay thin and 7 days don't turn into matchsticks.
double _barWidth(double width, int count) =>
    count == 0 ? 5 : (width / count * 0.5).clamp(3.0, 16.0);

/// Daily bars: dashed average line with a label, finger scrubbing,
/// and an optional period switcher.
///
/// [periods] are the switcher options in days (e.g. `[7, 30]`); an empty
/// list means no switcher. [initialPeriod] is the one selected initially (the
/// longest by default). [formatAxis] is a short single-line form of the
/// value for the average label; defaults to the first line of [formatValue].
class DailyBarChart extends StatefulWidget {
  const DailyBarChart({
    super.key,
    required this.points,
    required this.formatValue,
    this.height = 160,
    this.periods = const [],
    this.initialPeriod,
    this.formatAxis,
  });

  final List<ChartPoint> points;
  final String Function(double value) formatValue;
  final double height;
  final List<int> periods;
  final int? initialPeriod;
  final String Function(double value)? formatAxis;

  @override
  State<DailyBarChart> createState() => _DailyBarChartState();
}

class _DailyBarChartState extends State<DailyBarChart>
    with _Scrub<DailyBarChart> {
  int? _period;

  @override
  void initState() {
    super.initState();
    _period = widget.initialPeriod ??
        (widget.periods.isEmpty
            ? null
            : widget.periods.reduce((a, b) => a > b ? a : b));
  }

  List<ChartPoint> get _visible {
    final period = _period;
    final all = widget.points;
    if (period == null || period >= all.length) return all;
    return all.sublist(all.length - period);
  }

  String _axis(double value) =>
      widget.formatAxis?.call(value) ??
      widget.formatValue(value).split('\n').first;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final loc = _loc(context);
    final labelStyle = AppText.caption.copyWith(color: palette.textTertiary);
    final points = _visible;
    final count = points.length;
    final maxY = _maxOf(points);
    final average =
        count == 0 ? 0.0 : points.fold(0.0, (sum, p) => sum + p.value) / count;
    final selected = this.selected;
    final color = palette.chartLine;
    final summary = chartSummary(loc, points,
        formatValue: (v) => widget.formatValue(v).split('\n').first,
        trend: smoothed(points));

    final header = Row(
      children: [
        if (widget.periods.length > 1)
          _PeriodSwitch(
            periods: widget.periods,
            selected: _period,
            label: loc.chart_period_days,
            onSelected: (period) {
              HapticFeedback.selectionClick();
              setState(() {
                _period = period;
                this.selected = null;
              });
            },
          ),
        const SizedBox(width: AppSpacing.s),
        Expanded(
          child: count > 0 && average > 0
              ? ExcludeSemantics(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      CustomPaint(
                        size: const Size(12, 1),
                        painter: _DashPainter(palette.textTertiary),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: FitText(
                          loc.chart_average(_axis(average)),
                          alignment: Alignment.centerRight,
                          style: labelStyle,
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        header,
        const SizedBox(height: AppSpacing.s),
        Semantics(
          container: true,
          label: summary,
          child: ExcludeSemantics(
            child: SizedBox(
              height: widget.height,
              child: LayoutBuilder(builder: (context, constraints) {
                final width = constraints.maxWidth;
                final barWidth = _barWidth(width, count);
                // The last label is pinned inside the card and on a narrow
                // screen overlaps its neighbor («19.0928.09»). In that case the
                // neighbor is shifted left, down to an [AppSpacing.s] gap.
                // Font matches the label itself: style on top of DefaultTextStyle.
                final scaler = MediaQuery.textScalerOf(context);
                final measureStyle =
                    DefaultTextStyle.of(context).style.merge(labelStyle);
                double labelWidth(int i) => _textWidth(
                    _dayFormat.format(points[i].time), measureStyle, scaler);
                double nudge(int i) {
                  if (i >= count - 1) return 0;
                  final spacing = (width - barWidth) / (count - 1);
                  final right = barWidth / 2 + i * spacing + labelWidth(i) / 2;
                  // Left edge of the last label: pinned to the right edge
                  // (with the fitInside inset, 6 pt as in fl_chart) if it doesn't
                  // fit above its own bar.
                  const edge = 6.0;
                  final lastWidth = labelWidth(count - 1);
                  final lastLeft = (width - barWidth / 2 - lastWidth / 2)
                      .clamp(0.0, width - edge - lastWidth);
                  final overlap = right + AppSpacing.s - lastLeft;
                  return overlap > 0 ? -overlap : 0;
                }

                // Bar centers with spaceBetween: from barWidth/2 to
                // width − barWidth/2.
                int? indexAt(double dx) {
                  if (count == 0) return null;
                  if (count == 1) return 0;
                  final t = (dx - barWidth / 2) / (width - barWidth);
                  return (t * (count - 1)).round().clamp(0, count - 1);
                }

                return Stack(
                  children: [
                    scrubbable(
                      indexAt: indexAt,
                      child: BarChart(
                        duration: AppMotion.standard,
                        BarChartData(
                          alignment: BarChartAlignment.spaceBetween,
                          maxY: maxY > 0 ? maxY * 1.08 : null,
                          borderData: FlBorderData(show: false),
                          gridData: const FlGridData(show: false),
                          extraLinesData: ExtraLinesData(
                            horizontalLines: [
                              if (average > 0)
                                HorizontalLine(
                                  y: average,
                                  color: palette.textTertiary,
                                  strokeWidth: 1,
                                  dashArray: const [3, 3],
                                ),
                            ],
                          ),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(),
                            rightTitles: const AxisTitles(),
                            leftTitles: const AxisTitles(),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 24,
                                getTitlesWidget: (value, meta) {
                                  final i = value.toInt();
                                  if (!isDailyLabel(i, count)) {
                                    return const SizedBox.shrink();
                                  }
                                  // fitInside: the edge label («09.11»)
                                  // shifts inward instead of being clipped
                                  // by the card edge.
                                  return SideTitleWidget(
                                    meta: meta,
                                    space: AppSpacing.s,
                                    fitInside:
                                        SideTitleFitInsideData.fromTitleMeta(
                                            meta),
                                    child: Transform.translate(
                                      offset: Offset(nudge(i), 0),
                                      child: Text(
                                          _dayFormat.format(points[i].time),
                                          style: labelStyle),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barTouchData: const BarTouchData(enabled: false),
                          barGroups: [
                            for (var i = 0; i < count; i++)
                              BarChartGroupData(x: i, barRods: [
                                BarChartRodData(
                                  toY: points[i].value,
                                  // While scrubbing, the selected bar is bright,
                                  // the rest are dimmed.
                                  color: selected == null || selected == i
                                      ? color
                                      : color.withValues(alpha: 0.35),
                                  width: barWidth,
                                  borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(2)),
                                ),
                              ]),
                          ],
                        ),
                      ),
                    ),
                    if (selected != null && selected < count)
                      _Readout(
                        fraction: count == 1 ? 0.5 : selected / (count - 1),
                        text: '${_dayFormat.format(points[selected].time)} · '
                            '${_oneLine(widget.formatValue(points[selected].value))}',
                      ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}

/// Short dash: a sample of the average line in the legend.
class _DashPainter extends CustomPainter {
  const _DashPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, y), Offset(x + 3, y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Period switcher («7Д / 30Д») above the bars.
class _PeriodSwitch extends StatelessWidget {
  const _PeriodSwitch({
    required this.periods,
    required this.selected,
    required this.label,
    required this.onSelected,
  });

  final List<int> periods;
  final int? selected;
  final String Function(int days) label;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: palette.track,
        borderRadius: BorderRadius.circular(AppRadii.badge + 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final period in periods)
            Semantics(
              button: true,
              selected: period == selected,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: period == selected ? null : () => onSelected(period),
                child: AnimatedContainer(
                  duration: AppMotion.standard,
                  constraints: const BoxConstraints(minWidth: 40),
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s, vertical: 3),
                  decoration: BoxDecoration(
                    color: period == selected
                        ? palette.raised
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.badge),
                  ),
                  child: Text(
                    label(period),
                    textAlign: TextAlign.center,
                    style: AppText.micro.copyWith(
                      color: period == selected
                          ? palette.textPrimary
                          : palette.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Hashrate scale: Y-axis bounds and three labeled levels (min, middle,
/// max). Hashrate varies within a narrow range, and a zero-based axis turns
/// the line into a flat strip under the ceiling, so we take the data range
/// with a small margin. The margin is small (15%) so one deep dip doesn't
/// squash the rest of the line into a thread: the labels show the dip size.
({double lower, double upper, List<double> levels}) hashrateScale(
    List<ChartPoint> points) {
  final maxY = _maxOf(points);
  final minY = _minOf(points);
  final span = maxY - minY;
  if (span <= 0) {
    final pad = maxY > 0 ? maxY * 0.1 : 1.0;
    return (
      lower: (maxY - pad).clamp(0.0, double.infinity),
      upper: maxY + pad,
      levels: [maxY],
    );
  }
  final pad = span * 0.15;
  return (
    lower: (minY - pad).clamp(0.0, double.infinity),
    upper: maxY + pad,
    levels: [minY, (minY + maxY) / 2, maxY],
  );
}

/// Hashrate line: scale on the right (min / middle / max), dates below
/// (start / middle / end), finger scrubbing.
class HashrateChart extends StatefulWidget {
  const HashrateChart({
    super.key,
    required this.points,
    required this.formatValue,
    this.height = 140,
  });

  final List<ChartPoint> points;
  final String Function(double value) formatValue;

  /// Height of the line area; date labels go below it.
  final double height;

  @override
  State<HashrateChart> createState() => _HashrateChartState();
}

class _HashrateChartState extends State<HashrateChart>
    with _Scrub<HashrateChart> {
  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.length < 2) return const SizedBox.shrink();
    final palette = AppPalette.of(context);
    final loc = _loc(context);
    final labelStyle =
        AppText.caption.copyWith(color: palette.textTertiary, height: 1.2);
    final scale = hashrateScale(points);
    final range = scale.upper - scale.lower;
    final labels = [for (final v in scale.levels) widget.formatValue(v)];
    final color = palette.chartLine;
    final selected = this.selected;
    final count = points.length;

    // Scale column width follows the longest label (accounting for text
    // scaling); row height is used to pin the edge labels to the edges.
    final textScaler = MediaQuery.textScalerOf(context);
    var measuredWidth = 0.0;
    var labelHeight = 0.0;
    for (final label in labels) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: labelStyle),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      if (painter.width > measuredWidth) measuredWidth = painter.width;
      if (painter.height > labelHeight) labelHeight = painter.height;
      painter.dispose();
    }

    final dateFormat = _spansDays(points) ? _dayFormat : _hourFormat;
    final dates = [
      points.first.time,
      points[(count - 1) ~/ 2].time,
      points.last.time,
    ];

    return Semantics(
      container: true,
      label: chartSummary(loc, points, formatValue: widget.formatValue),
      child: ExcludeSemantics(
        child: LayoutBuilder(builder: (context, outer) {
          // The scale is at most 40% of the chart: with large text the label
          // gets clipped instead of eating the line.
          final labelWidth =
              (measuredWidth + AppSpacing.s).clamp(0.0, outer.maxWidth * 0.4);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: widget.height,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: LayoutBuilder(builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        int? indexAt(double dx) => (dx / width * (count - 1))
                            .round()
                            .clamp(0, count - 1);

                        return Stack(
                          children: [
                            scrubbable(
                              indexAt: indexAt,
                              child: LineChart(
                                duration: AppMotion.standard,
                                _lineData(palette, scale, color, selected),
                              ),
                            ),
                            if (selected != null && selected < count)
                              _Readout(
                                fraction: selected / (count - 1),
                                text:
                                    '${_timeFormat.format(points[selected].time)} · '
                                    '${widget.formatValue(points[selected].value)}',
                              ),
                          ],
                        );
                      }),
                    ),
                    SizedBox(
                      width: labelWidth,
                      child: Stack(
                        children: [
                          for (var i = 0; i < scale.levels.length; i++)
                            Positioned(
                              right: 0,
                              top: ((scale.upper - scale.levels[i]) /
                                          range *
                                          widget.height -
                                      labelHeight / 2)
                                  .clamp(
                                      0.0,
                                      (widget.height - labelHeight)
                                          .clamp(0.0, double.infinity)),
                              left: 0,
                              // «1383 EH/s» keeps all digits: if it doesn't fit, it
                              // scales down.
                              child: FitText(
                                labels[i],
                                alignment: Alignment.centerRight,
                                style: labelStyle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Padding(
                padding: EdgeInsets.only(right: labelWidth),
                child: Row(
                  children: [
                    // Start, middle, end: each label gets a third of the
                    // width; on a narrow screen it scales down instead of overflowing.
                    for (final (date, align) in [
                      (dates[0], Alignment.centerLeft),
                      (dates[1], Alignment.center),
                      (dates[2], Alignment.centerRight),
                    ])
                      Expanded(
                        child: FitText(
                          dateFormat.format(date),
                          alignment: align,
                          style: labelStyle,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  LineChartData _lineData(
    AppPalette palette,
    ({double lower, double upper, List<double> levels}) scale,
    Color color,
    int? selected,
  ) {
    final points = widget.points;
    return LineChartData(
      minY: scale.lower,
      maxY: scale.upper,
      minX: 0,
      maxX: (points.length - 1).toDouble(),
      borderData: FlBorderData(show: false),
      gridData: const FlGridData(show: false),
      titlesData: const FlTitlesData(show: false),
      lineTouchData: const LineTouchData(enabled: false),
      // Scale lines sit exactly at the labeled levels.
      extraLinesData: ExtraLinesData(
        horizontalLines: [
          for (final y in scale.levels)
            HorizontalLine(y: y, color: palette.hairline, strokeWidth: 0.5),
        ],
        verticalLines: [
          if (selected != null)
            VerticalLine(
              x: selected.toDouble(),
              color: palette.textTertiary,
              strokeWidth: 0.5,
            ),
        ],
      ),
      lineBarsData: [
        LineChartBarData(
          spots: [
            for (var i = 0; i < points.length; i++)
              FlSpot(i.toDouble(), points[i].value),
          ],
          isCurved: true,
          preventCurveOverShooting: true,
          color: color,
          barWidth: 2,
          dotData: FlDotData(
            show: selected != null,
            checkToShowDot: (spot, _) => spot.x == selected,
            getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
              radius: 3.5,
              color: color,
              strokeWidth: 2,
              strokeColor: palette.surface,
            ),
          ),
          belowBarData: BarAreaData(
            show: true,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                color.withValues(alpha: 0.16),
                color.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
