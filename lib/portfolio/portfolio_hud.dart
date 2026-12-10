// First Portfolio screen (HUD): farm status row, offline worker
// alert, upcoming payouts. Calculations are pure functions below; widgets
// only display.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/widgets.dart';

/// Overall status of the wallet's farms.
enum FarmState { allOnline, someOffline, allOffline, noDevices }

FarmState farmState(Portfolio portfolio) {
  final total = portfolio.workersTotal;
  final online = portfolio.workersOnline;
  if (total <= 0) return FarmState.noDevices;
  if (online >= total) return FarmState.allOnline;
  if (online <= 0) return FarmState.allOffline;
  return FarmState.someOffline;
}

/// Data older than this is considered stale: the freshness label turns yellow.
const staleAfter = Duration(minutes: 15);

/// Offline workers with their coin: the one silent the longest comes first.
List<({CoinStats coin, WorkerStat worker})> offlineWorkers(
    Portfolio portfolio) {
  final result = [
    for (final coin in portfolio.coins)
      for (final worker in coin.stats.workers)
        if (worker.offline) (coin: coin, worker: worker),
  ];
  final epoch = DateTime.fromMillisecondsSinceEpoch(0);
  result.sort((a, b) =>
      (a.worker.lastBeat ?? epoch).compareTo(b.worker.lastBeat ?? epoch));
  return result;
}

/// Average daily income over 7 days, in USD.
double averageDailyUsd(Portfolio portfolio) =>
    portfolio.rewardUsd(RewardPeriod.week) / 7;

/// Small wallet (mockup C): 24h income is shown as «< $0.01» or the balance
/// is below 30 days of income. Then payout progress appears below the card.
/// With no income over the week there's nothing to go by — the mode stays off.
bool isSmallWallet(Portfolio portfolio, String currency) {
  final average = averageDailyUsd(portfolio);
  if (average <= 0) return false;
  final day = portfolio.rewardUsd(RewardPeriod.day);
  final tiny = Money.format(day, currency, portfolio.rates).startsWith('<');
  return tiny || portfolio.balanceUsd < average * 30;
}

/// The card's headline figure is average daily income instead of balance. Only
/// if the average income itself is visible in the user's currency: «≈ < $0.01»
/// says nothing, so the balance stays.
bool showsIncomeHeadline(Portfolio portfolio, String currency) =>
    isSmallWallet(portfolio, currency) &&
    !Money.format(averageDailyUsd(portfolio), currency, portfolio.rates)
        .startsWith('<');

/// «23 мин», «4 ч», «2 дн.» — how long the state has lasted.
String formatDurationShort(BuildContext context, Duration d) {
  if (d.inHours < 1) {
    return context.loc.duration_minutes(d.inMinutes < 1 ? 1 : d.inMinutes);
  }
  if (d.inDays < 1) return context.loc.duration_hours(d.inHours);
  return context.loc.duration_days(d.inDays);
}

/// «40 с назад», «5 мин назад»: seconds in tens, so the label doesn't
/// flicker every second.
String freshnessText(BuildContext context, DateTime loadedAt, DateTime now) {
  final diff = now.difference(loadedAt);
  if (diff.inSeconds < 10) return context.loc.ago_just_now;
  if (diff.inMinutes < 1) {
    return context.loc.ago_seconds(diff.inSeconds ~/ 10 * 10);
  }
  final ago = timeAgo(loadedAt, now: now);
  return switch (ago.unit) {
    AgoUnit.justNow => context.loc.ago_just_now,
    AgoUnit.minutes => context.loc.ago_minutes(ago.count),
    AgoUnit.hours => context.loc.ago_hours(ago.count),
    AgoUnit.days => context.loc.ago_days(ago.count),
  };
}

/// Line under the title: «● 11 из 12 в сети · обновлено 40 с назад».
/// Per-coin hashrate is on the «Аппараты» tab; here only "is everything OK".
/// A single phrase for VoiceOver. The freshness label updates itself every 10 s.
class StatusStrip extends StatefulWidget {
  const StatusStrip({super.key, required this.portfolio, this.now});

  final Portfolio portfolio;

  /// Current time for tests; defaults to the device clock.
  final DateTime Function()? now;

  @override
  State<StatusStrip> createState() => _StatusStripState();
}

class _StatusStripState extends State<StatusStrip> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Only repaints the «N с назад» label, no requests.
    _ticker = Timer.periodic(
        const Duration(seconds: 10), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final portfolio = widget.portfolio;
    final now = (widget.now ?? DateTime.now)();
    final stale = now.difference(portfolio.loadedAt) > staleAfter;
    final ago = freshnessText(context, portfolio.loadedAt, now);
    final total = portfolio.workersTotal;
    final online = portfolio.workersOnline;

    // The dot color is the row's only colored element: green, yellow,
    // red, or gray if there are no workers.
    final color = WorkersBadge.dotColor(palette, online, total);
    final devices = total > 0
        ? context.loc.devices_summary(online, total)
        : context.loc.hud_no_devices;
    final freshness =
        stale ? context.loc.hud_stale(ago) : context.loc.hud_updated(ago);

    final phrase = [
      total > 0
          ? context.loc.hud_devices_online(online, total)
          : context.loc.hud_no_devices,
      stale ? context.loc.data_stale(ago) : context.loc.updated_ago(ago),
    ].join('. ');

    final caption = AppText.caption.copyWith(color: palette.textSecondary);
    return Semantics(
      container: true,
      label: phrase,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.m),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            StatusDot(color: color, size: 7),
            const SizedBox(width: AppSpacing.s),
            Flexible(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: devices),
                  const TextSpan(text: ' · '),
                  TextSpan(
                    text: freshness,
                    style: stale
                        ? TextStyle(
                            color: palette.warning, fontWeight: FontWeight.w600)
                        : TextStyle(color: palette.textTertiary),
                  ),
                ]),
                style: caption,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Alert row above the balance: shown only when a worker is offline.
/// «rig-07 не на связи 23 мин ›» — tapping opens the «Аппараты» tab.
class OfflineAlert extends StatelessWidget {
  const OfflineAlert(
      {super.key, required this.portfolio, required this.onTap, this.now});

  final Portfolio portfolio;
  final VoidCallback onTap;
  final DateTime Function()? now;

  /// How many workers are offline: from pool counters, or from the worker
  /// list if it's more detailed.
  static int offlineCount(Portfolio portfolio) {
    final byCounters = portfolio.workersTotal - portfolio.workersOnline;
    final listed = offlineWorkers(portfolio).length;
    return byCounters > listed ? byCounters : listed;
  }

  @override
  Widget build(BuildContext context) {
    final count = offlineCount(portfolio);
    return Reveal(
      visible: count > 0,
      child: count > 0 ? _row(context, count) : const SizedBox.shrink(),
    );
  }

  Widget _row(BuildContext context, int count) {
    final palette = AppPalette.of(context);
    final workers = offlineWorkers(portfolio);
    final String text;
    if (count == 1 && workers.isNotEmpty) {
      final worker = workers.first.worker;
      final beat = worker.lastBeat;
      text = beat == null
          ? context.loc.worker_offline(worker.name)
          : context.loc.worker_offline_for(
              worker.name,
              formatDurationShort(
                  context, (now ?? DateTime.now)().difference(beat)));
    } else {
      text = context.loc.workers_offline_count(count);
    }
    final allDown = farmState(portfolio) == FarmState.allOffline;
    final color = allDown ? palette.negative : palette.warning;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.m),
      child: Semantics(
        button: true,
        label: text,
        excludeSemantics: true,
        child: Material(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadii.button),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.l, vertical: AppSpacing.m),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 18, color: color),
                  const SizedBox(width: AppSpacing.m),
                  Expanded(
                    child: Text(text,
                        style: AppText.label.copyWith(
                            color: palette.textPrimary,
                            fontWeight: FontWeight.w500)),
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Icon(Icons.chevron_right_rounded,
                      size: 20, color: palette.textTertiary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// «Ближайшие выплаты» (mockup C): coin progress to the pool threshold and an
/// estimate of when it's reached. Nearest first, at most [maxRows]: the block
/// shouldn't push the coin list far down.
class UpcomingPayouts extends StatelessWidget {
  const UpcomingPayouts({super.key, required this.portfolio});

  final Portfolio portfolio;

  static const maxRows = 3;

  static List<CoinStats> coinsWithThreshold(Portfolio portfolio) {
    const never = Duration(days: 100000);
    return [
      for (final coin in portfolio.coins)
        // A coin with no balance and no income won't reach a payout — skip the noise.
        if (coin.stats.payoutProgress != null &&
            (coin.stats.pending > 0 || coin.stats.timeToPayout != null))
          coin,
    ]..sort((a, b) => (a.stats.timeToPayout ?? never)
        .compareTo(b.stats.timeToPayout ?? never));
  }

  @override
  Widget build(BuildContext context) {
    final coins = coinsWithThreshold(portfolio).take(maxRows).toList();
    if (coins.isEmpty) return const SizedBox.shrink();
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: context.loc.upcoming_payouts,
          trailing: Text(context.loc.pool_threshold),
        ),
        SurfaceList(
          dividerIndent: AppSpacing.l,
          children: [
            for (final coin in coins) _PayoutRow(coin: coin, palette: palette),
          ],
        ),
      ],
    );
  }
}

/// «KAS  9.2 из 50» — a row with regular word wrapping. If wrapping would
/// split a number («100» / «000») or a word is longer than the line (an
/// 8-letter ticker), the ticker goes first and the progress second, whole
/// and scaled down when space is short.
class _PayoutProgress extends StatelessWidget {
  const _PayoutProgress(
      {required this.symbol, required this.progress, required this.palette});

  final String symbol;
  final String progress;
  final AppPalette palette;

  /// A number with thousands separators, or a single word.
  static final _token = RegExp(r'\d[\d .,\u00A0\u202F]*\d|\S+');

  @override
  Widget build(BuildContext context) {
    final symbolStyle = AppText.bodyStrong.copyWith(color: palette.textPrimary);
    final progressStyle =
        AppText.caption.copyWith(color: palette.textSecondary);
    final line = TextSpan(children: [
      TextSpan(text: '$symbol  ', style: symbolStyle),
      TextSpan(text: progress),
    ]);
    return LayoutBuilder(builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(
            style: DefaultTextStyle.of(context).style.merge(progressStyle),
            children: [line]),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: constraints.maxWidth);
      final plain = line.toPlainText();
      final fits = _token.allMatches(plain).every((m) =>
          painter
              .getBoxesForSelection(
                  TextSelection(baseOffset: m.start, extentOffset: m.end))
              .map((box) => box.top.round())
              .toSet()
              .length <=
          1);
      painter.dispose();
      if (fits) return Text.rich(line, style: progressStyle);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(symbol,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: symbolStyle),
          FitText(progress, style: progressStyle),
        ],
      );
    });
  }
}

class _PayoutRow extends StatelessWidget {
  const _PayoutRow({required this.coin, required this.palette});

  final CoinStats coin;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final stats = coin.stats;
    final progress = context.loc.payout_progress(
        _short(stats.pending), formatRound(stats.payoutThreshold));
    final eta = payoutEta(context, stats.timeToPayout);
    return Semantics(
      label: '${coin.symbol}: $progress. $eta',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.l, vertical: AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _PayoutProgress(
                      symbol: coin.symbol,
                      progress: progress,
                      palette: palette),
                ),
                const SizedBox(width: AppSpacing.s),
                // A long label («Нет дохода за 24 ч») wraps instead of
                // pushing the progress past the edge.
                Flexible(
                  child: Text(eta,
                      textAlign: TextAlign.end,
                      style: AppText.label.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: stats.payoutProgress,
                minHeight: 4,
                color: palette.chartLine,
                backgroundColor: palette.elevated,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Three significant digits: «0.97», «9.2», «0.045», «1 280».
  static String _short(double value) {
    if (value <= 0) return '0';
    if (value >= 1000) return formatRound(value.roundToDouble());
    return formatRound(double.parse(value.toStringAsPrecision(3)));
  }
}

/// «≈ 5 ч», «≈ 3 дн.», «В ближайшую выплату»; with no income we say so.
/// Same as on the coin screen; beyond a year the exact day count means nothing.
String payoutEta(BuildContext context, Duration? left) {
  if (left == null) return context.loc.payout_no_earnings;
  if (left == Duration.zero) return context.loc.payout_with_next_run;
  if (left > const Duration(days: 365)) return context.loc.payout_over_year;
  if (left < const Duration(hours: 24)) {
    return context.loc.payout_in_hours(
        left.inMinutes < 60 ? 1 : (left.inMinutes / 60).round());
  }
  return context.loc.payout_in_days((left.inHours / 24).round());
}
