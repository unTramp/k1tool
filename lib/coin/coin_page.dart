import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wallet/coin/rewards_by_day.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/coin/worker_row.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/widgets.dart';
import 'package:wallet/widgets/charts.dart';

class CoinPage extends StatelessWidget {
  const CoinPage({super.key, required this.poolId, this.initialTab});

  final String poolId;

  /// `workers`: open directly on the workers tab (from the Portfolio sheet).
  final String? initialTab;

  @override
  Widget build(BuildContext context) {
    final portfolio =
        context.select((PortfolioBloc bloc) => bloc.state.portfolio);
    final refreshing =
        context.select((PortfolioBloc bloc) => bloc.state.refreshing);
    final failed = context.select(
        (PortfolioBloc bloc) => bloc.state.status == PortfolioStatus.error);
    final bloc = context.read<PortfolioBloc>();
    final coin = portfolio?.coin(poolId);
    final currency = context.select((SettingsCubit c) => c.state.currency);
    final palette = AppPalette.of(context);
    // Wallet in the explorer is a header action, not a button mid-screen.
    final explorer = coin == null || portfolio == null
        ? ''
        : coin.stats.pool.explorerAddr
            .replaceAll('%wallet%', portfolio.walletId);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: coin == null
            ? null
            : Row(
                children: [
                  CoinAvatar(poolId: poolId, size: 28),
                  const SizedBox(width: AppSpacing.s + 2),
                  Flexible(
                    child: Text(
                      coin.name,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title.copyWith(color: palette.textPrimary),
                    ),
                  ),
                ],
              ),
        actions: [
          if (explorer.startsWith('http'))
            IconButton(
              tooltip: context.loc.view_in_explorer,
              icon: Icon(Icons.open_in_new_rounded,
                  size: 22, color: palette.textSecondary),
              onPressed: () => launchUrl(Uri.parse(explorer),
                  mode: LaunchMode.externalApplication),
            ),
          const SizedBox(width: AppSpacing.xs),
        ],
        bottom: RefreshBar(active: refreshing && coin != null),
      ),
      body: coin == null || portfolio == null
          ? EmptyState(
              icon: Icons.search_off_rounded,
              title: context.loc.no_activity,
              actionLabel: MaterialLocalizations.of(context).backButtonTooltip,
              onAction: () => Navigator.of(context).maybePop(),
            )
          : RefreshIndicator.adaptive(
              color: palette.accent,
              backgroundColor: palette.surface,
              // User gesture: full check of all pools (in case there's a new coin).
              onRefresh: () => bloc.refresh(full: true),
              child: _CoinContent(
                coin: coin,
                initialTab: initialTab == 'workers'
                    ? _CoinTab.workers
                    : _CoinTab.earnings,
                // The coin is shown from stale data: a general failure or its pool failed.
                error: failed || portfolio.staleCoins.contains(poolId)
                    ? (
                        updated: formatUpdated(portfolio.loadedAt),
                        refreshing: refreshing,
                        retry: () => bloc
                            .add(const PortfolioRefreshRequested(full: true)),
                      )
                    : null,
                money: (usd) => Money.format(usd, currency, portfolio.rates),
                price: (usd) => formatPrice(usd, currency, portfolio.rates),
              ),
            ),
    );
  }
}

enum _CoinTab { earnings, workers, rewards }

class _CoinContent extends StatefulWidget {
  const _CoinContent({
    required this.coin,
    required this.initialTab,
    required this.error,
    required this.money,
    required this.price,
  });

  final CoinStats coin;
  final _CoinTab initialTab;

  /// The last refresh failed: a banner with the data time and a retry.
  final ({String updated, bool refreshing, VoidCallback retry})? error;
  final String Function(double usd) money;
  final String Function(double usd) price;

  @override
  State<_CoinContent> createState() => _CoinContentState();
}

class _CoinContentState extends State<_CoinContent>
    with SingleTickerProviderStateMixin {
  late var _tab = widget.initialTab;
  final _scroll = ScrollController();

  /// Header above the tabs: its height tells whether the tabs are pinned.
  final _headerKey = GlobalKey();

  /// The new tab fades in in place of the old one: no overlap of two tabs and
  /// no height jump, as happened with AnimatedSwitcher.
  late final _fade = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 150), value: 1);

  @override
  void dispose() {
    _fade.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _select(int index) {
    setState(() => _tab = _CoinTab.values[index]);
    _fade.forward(from: 0);
    // Tabs are pinned at the top, so a new tab starts from the first row, not
    // from the middle where the previous one stopped.
    final header = _headerKey.currentContext?.size?.height;
    if (header != null &&
        _scroll.hasClients &&
        _scroll.offset > header + AppSpacing.s) {
      _scroll.jumpTo(header + AppSpacing.s);
    }
  }

  @override
  Widget build(BuildContext context) {
    final coin = widget.coin;
    final money = widget.money;
    final stats = coin.stats;
    final symbol = coin.symbol;
    final palette = AppPalette.of(context);
    String coins(double value) => '${formatCoins(value)} $symbol';

    // The pool's "coins per day" estimate is zero without hashrate, even if
    // coins came in. Then show the 24 h actual, same as the payout forecast.
    final daily = stats.coinsPerDay > 0
        ? stats.coinsPerDay
        : (stats.rewards[RewardPeriod.day] ?? 0);
    // A negative immature balance is a pool adjustment, not the user's
    // debt: it reads as an error, so we show zero.
    final immature = math.max(0.0, stats.immature);

    final error = widget.error;
    final header = Column(
      key: _headerKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          visible: error != null,
          child: error == null
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.l),
                  child: InlineError(
                    message: context.loc.couldnt_refresh,
                    detail: context.loc.last_updated(error.updated),
                    actionLabel: context.loc.retry,
                    busy: error.refreshing,
                    onAction: error.retry,
                  ),
                ),
        ),
        _CoinSummary(coin: coin, money: money, price: widget.price),
        const SizedBox(height: AppSpacing.xl),
        _MetricStrip(tiles: [
          MetricTileData(
            label: context.loc.estimated_daily,
            value: coins(daily),
            subValue: '≈ ${money(coin.toUsd(daily))}',
          ),
          MetricTileData(
            label: context.loc.immature,
            value: coins(immature),
            subValue: '≈ ${money(coin.toUsd(immature))}',
          ),
          MetricTileData(
            label: context.loc.total_paid,
            value: coins(stats.paid),
            subValue: '≈ ${money(coin.paidUsd)}',
          ),
        ]),
        if (stats.payoutProgress case final progress?) ...[
          const SizedBox(height: AppSpacing.m),
          ProgressRow(
            label: context.loc.next_payout,
            value: _payoutEta(context, stats.timeToPayout),
            progress: progress,
            caption: context.loc.payout_progress(formatCoins(stats.pending),
                '${formatRound(stats.payoutThreshold)} $symbol'),
          ),
        ],
      ],
    );

    const sidePadding = EdgeInsets.symmetric(horizontal: AppSpacing.screen);

    return CustomScrollView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: sidePadding.copyWith(top: AppSpacing.s),
          sliver: SliverToBoxAdapter(child: header),
        ),
        // Tabs are pinned: the view can be switched from anywhere in the list.
        SliverPersistentHeader(
          pinned: true,
          delegate: _TabsHeader(
            background: palette.background,
            hairline: palette.hairline,
            tabs: SegmentedTabs(
              labels: [
                context.loc.tab_earnings,
                stats.workersTotal > 0
                    ? '${context.loc.tab_workers} ${stats.workersOnline}/${stats.workersTotal}'
                    : context.loc.tab_workers,
                context.loc.tab_rewards,
              ],
              index: _tab.index,
              onChanged: _select,
            ),
          ),
        ),
        SliverPadding(
          padding:
              sidePadding.copyWith(top: AppSpacing.s, bottom: AppSpacing.xxxl),
          sliver: SliverFadeTransition(
            opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
            sliver: SliverMainAxisGroup(
              key: ValueKey(_tab),
              slivers: switch (_tab) {
                _CoinTab.earnings => [
                    SliverToBoxAdapter(
                        child: _EarningsTab(coin: coin, money: money)),
                  ],
                // There can be hundreds of workers: rows are built lazily.
                _CoinTab.workers => [
                    SliverToBoxAdapter(child: _WorkersHeader(stats: stats)),
                    if (stats.workers.isNotEmpty)
                      SurfaceSliverList(
                        dividerIndent: 35,
                        itemCount: stats.workers.length,
                        itemBuilder: (context, i) =>
                            WorkerRow(worker: stats.workers[i]),
                      ),
                  ],
                _CoinTab.rewards => [
                    SliverToBoxAdapter(
                      child: stats.recentRewards.isEmpty
                          ? EmptyState(
                              compact: true,
                              icon: Icons.toll_outlined,
                              title: context.loc.no_rewards,
                              message: context.loc.no_rewards_desc,
                            )
                          : _RewardsTable(coin: coin, money: money),
                    ),
                  ],
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Pinned tab bar: screen background under it, a hairline when
/// content scrolls under the bar.
class _TabsHeader extends SliverPersistentHeaderDelegate {
  const _TabsHeader(
      {required this.tabs, required this.background, required this.hairline});

  final SegmentedTabs tabs;
  final Color background;
  final Color hairline;

  static const _extent = 40.0 + AppSpacing.s * 2;

  @override
  double get minExtent => _extent;
  @override
  double get maxExtent => _extent;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        border: Border(
          bottom: BorderSide(
              color: overlapsContent || shrinkOffset > 0
                  ? hairline
                  : Colors.transparent,
              width: 0.5),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screen, vertical: AppSpacing.s),
        child: tabs,
      ),
    );
  }

  @override
  bool shouldRebuild(_TabsHeader old) =>
      old.tabs.index != tabs.index ||
      old.tabs.labels.join() != tabs.labels.join() ||
      old.background != background ||
      old.hairline != hairline;
}

/// The screen's key figure is the user's balance in coins and money; price
/// and 24 h change go on the second line. A small income chart on the right.
class _CoinSummary extends StatelessWidget {
  const _CoinSummary(
      {required this.coin, required this.money, required this.price});

  final CoinStats coin;
  final String Function(double usd) money;
  final String Function(double usd) price;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final stats = coin.stats;
    final balance = '${formatCoins(stats.balance)} ${coin.symbol}';
    final balanceUsd = '≈ ${money(coin.balanceUsd)}';
    final priceText = price(stats.pool.priceUsd);
    final change = formatPercent(stats.pool.change24h);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The amount reads as one phrase: «К выплате, 0.04494 ETC, ≈ $0.30».
              Semantics(
                container: true,
                label: '${context.loc.pending}, $balance, $balanceUsd',
                excludeSemantics: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.loc.pending,
                        style: AppText.caption
                            .copyWith(color: palette.textSecondary)),
                    const SizedBox(height: AppSpacing.xs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(balance,
                          maxLines: 1,
                          style: AppText.display
                              .copyWith(color: palette.textPrimary)),
                    ),
                    const SizedBox(height: 2),
                    FitText(balanceUsd,
                        style: AppText.body
                            .copyWith(color: palette.textSecondary)),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s),
              Semantics(
                container: true,
                label: '${context.loc.coin_price}, $priceText, $change',
                excludeSemantics: true,
                child: Wrap(
                  spacing: AppSpacing.s,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('${coin.symbol} $priceText',
                        style: AppText.caption.copyWith(
                            color: palette.textSecondary,
                            fontWeight: FontWeight.w600)),
                    ChangeBadge(percent: stats.pool.change24h),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (stats.dailyRewards.length > 1) ...[
          const SizedBox(width: AppSpacing.l),
          SizedBox(
            width: 88,
            child: Sparkline(
              height: 40,
              points: completedDays([
                for (final day in stats.dailyRewards)
                  (time: day.day, value: day.amount),
              ]),
            ),
          ),
        ],
      ],
    );
  }
}

/// Three secondary metrics in one low strip, so the tabs and their
/// content fit on the first screen. With large text the strip
/// becomes a list of rows: three columns don't fit at 2×.
class _MetricStrip extends StatelessWidget {
  const _MetricStrip({required this.tiles});

  final List<MetricTileData> tiles;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final large = MediaQuery.textScalerOf(context).scale(10) > 13;
    if (large) {
      // Label on its own line above the value: next to it, at ×2 it gets clipped.
      return SurfaceList(children: [
        for (final tile in tiles)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.l, vertical: AppSpacing.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tile.label,
                      style: AppText.caption
                          .copyWith(color: palette.textSecondary)),
                  const SizedBox(height: AppSpacing.xs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(tile.value,
                        maxLines: 1,
                        style: AppText.bodyStrong
                            .copyWith(color: palette.textPrimary)),
                  ),
                  if (tile.subValue case final sub?)
                    Text(sub,
                        style: AppText.caption
                            .copyWith(color: palette.textTertiary)),
                ],
              ),
            ),
          ),
      ]);
    }
    return AppSurface(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) VerticalDivider(width: 0.5, color: palette.hairline),
              Expanded(
                child: MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                        AppSpacing.m, AppSpacing.m, AppSpacing.s, AppSpacing.m),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        WordWrapText(tiles[i].label,
                            style: AppText.caption
                                .copyWith(color: palette.textSecondary)),
                        const Spacer(),
                        const SizedBox(height: AppSpacing.xs),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(tiles[i].value,
                              maxLines: 1,
                              style: AppText.bodyStrong
                                  .copyWith(color: palette.textPrimary)),
                        ),
                        if (tiles[i].subValue case final sub?)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(sub,
                                maxLines: 1,
                                style: AppText.caption
                                    .copyWith(color: palette.textTertiary)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EarningsTab extends StatelessWidget {
  const _EarningsTab({required this.coin, required this.money});

  final CoinStats coin;
  final String Function(double usd) money;

  @override
  Widget build(BuildContext context) {
    final stats = coin.stats;
    String coins(double value) => '${formatCoins(value)} ${coin.symbol}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SurfaceList(
          children: [
            for (final (period, label) in [
              (RewardPeriod.hour, context.loc.period_1h),
              (RewardPeriod.halfDay, context.loc.period_12h),
              (RewardPeriod.day, context.loc.period_24h),
              (RewardPeriod.today, context.loc.period_today),
              (RewardPeriod.yesterday, context.loc.period_yesterday),
              (RewardPeriod.week, context.loc.period_7d),
              (RewardPeriod.month, context.loc.period_30d),
            ])
              MergeSemantics(
                child: MetricRow(
                  label: label,
                  value: money(coin.rewardUsd(period)),
                  subValue: coins(stats.rewards[period] ?? 0),
                ),
              ),
          ],
        ),
        if (stats.dailyRewards.any((d) => d.amount > 0)) ...[
          SectionHeader(title: context.loc.daily_earnings),
          AppSurface(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.l, AppSpacing.xl, AppSpacing.l, AppSpacing.m),
            child: DailyBarChart(
              periods: const [7, 30],
              points: [
                for (final day in stats.dailyRewards)
                  (time: day.day, value: day.amount),
              ],
              formatValue: (value) =>
                  '${coins(value)}\n${money(coin.toUsd(value))}',
            ),
          ),
        ],
      ],
    );
  }
}

/// Hashrate, chart and list header; the rows are a [SurfaceSliverList].
/// With no devices, three «0 H/s» mean nothing, so the empty state stays.
class _WorkersHeader extends StatelessWidget {
  const _WorkersHeader({required this.stats});

  final MinerStats stats;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final hashrates = [
      (context.loc.current_hashrate, stats.curHashrateStr),
      (context.loc.average_hashrate, stats.avgHashrateStr),
      (context.loc.hashrate_24, stats.dayHashrateStr),
    ];
    final hasHashrate = stats.workers.isNotEmpty ||
        hashrates.any((h) => !isZeroHashrateString(h.$2));
    final hasChart = stats.hashrateChart.length > 1 &&
        stats.hashrateChart.any((p) => p.hashrate > 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasHashrate)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (label, value) in hashrates)
                  Expanded(
                    child: MergeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label,
                              style: AppText.caption
                                  .copyWith(color: palette.textSecondary)),
                          const SizedBox(height: AppSpacing.xs),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(formatHashrateString(value),
                                maxLines: 1,
                                style: AppText.bodyStrong
                                    .copyWith(color: palette.textPrimary)),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (hasChart) ...[
          const SizedBox(height: AppSpacing.xl),
          HashrateChart(
            points: [
              for (final point in stats.hashrateChart)
                (time: point.time, value: point.hashrate),
            ],
            formatValue: formatHashrate,
          ),
        ],
        SectionHeader(
          title: context.loc.workers,
          trailing: Text(
            '${stats.workersOnline} / ${stats.workersTotal}',
            style: AppText.caption.copyWith(
              color: stats.workersOnline > 0
                  ? palette.positive
                  : palette.textTertiary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (stats.workers.isEmpty)
          AppSurface(
            child: EmptyState(
              compact: true,
              icon: Icons.memory_rounded,
              title: context.loc.no_active_workers,
              message: context.loc.no_active_workers_desc,
            ),
          ),
      ],
    );
  }
}

/// Rewards by day: «Сегодня», «Вчера» (today, yesterday), then dates; a row
/// has time, luck and amount. Block number and link are in the tap sheet.
class _RewardsTable extends StatefulWidget {
  const _RewardsTable({required this.coin, required this.money});

  final CoinStats coin;
  final String Function(double usd) money;

  @override
  State<_RewardsTable> createState() => _RewardsTableState();
}

class _RewardsTableState extends State<_RewardsTable> {
  static const _pageSize = 10;
  static final _timeFormat = DateFormat('HH:mm');
  var _visible = _pageSize;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final symbol = widget.coin.symbol;
    final rewards = widget.coin.stats.recentRewards;
    final days = groupRewardsByDay(rewards.take(_visible).toList());
    final locale = Localizations.localeOf(context).toLanguageTag();
    final headerStyle = AppText.caption.copyWith(color: palette.textTertiary);

    String dayTitle(RewardDay day) => switch (day.kind) {
          RewardDayKind.today => context.loc.period_today,
          RewardDayKind.yesterday => context.loc.period_yesterday,
          RewardDayKind.earlier => DateFormat.MMMMd(locale).format(day.day),
        };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Column headers, once above all days.
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.l, AppSpacing.s, AppSpacing.s + 22, 0),
            child: _RewardColumns(
              time: Text(context.loc.time, style: headerStyle),
              luck: Text(context.loc.luck,
                  textAlign: TextAlign.end, style: headerStyle),
              amount:
                  Text(symbol, textAlign: TextAlign.end, style: headerStyle),
            ),
          ),
        ),
        for (final day in days) ...[
          SectionHeader(
            title: dayTitle(day),
            trailing: FitText('${formatCoins(day.total)} $symbol',
                alignment: Alignment.centerRight),
          ),
          SurfaceList(
            children: [
              for (final reward in day.entries)
                _RewardRow(
                  reward: reward,
                  time: _timeFormat.format(reward.time.toLocal()),
                  dayTitle: dayTitle(day),
                  symbol: symbol,
                  onTap: () => _showRewardSheet(context,
                      reward: reward, coin: widget.coin, money: widget.money),
                ),
            ],
          ),
        ],
        if (_visible < rewards.length)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s),
            child: TextButton(
              onPressed: () => setState(() => _visible += _pageSize),
              child: Text(context.loc.show_more),
            ),
          ),
      ],
    );
  }
}

/// Shared column layout for reward headers and rows.
class _RewardColumns extends StatelessWidget {
  const _RewardColumns(
      {required this.time, required this.luck, required this.amount});

  final Widget time;
  final Widget luck;
  final Widget amount;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(flex: 3, child: time),
        Expanded(flex: 3, child: luck),
        Expanded(flex: 5, child: amount),
      ]);
}

/// Luck ≤ 100%: block found faster than expected (good); above: slower.
Color _luckColor(AppPalette palette, int luck) =>
    luck <= 100 ? palette.positive : palette.warning;

class _RewardRow extends StatelessWidget {
  const _RewardRow({
    required this.reward,
    required this.time,
    required this.dayTitle,
    required this.symbol,
    required this.onTap,
  });

  final RewardEntry reward;
  final String time;
  final String dayTitle;
  final String symbol;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final cellStyle = AppText.table.copyWith(color: palette.textPrimary);
    final amount = formatCoins(reward.amount);

    // The row reads as one phrase: «Сегодня 15:24, Удача 141%, 0.000001 ETC».
    return Semantics(
      button: true,
      label: '$dayTitle $time, ${context.loc.luck} ${reward.luck}%, '
          '$amount $symbol',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.l, AppSpacing.m, AppSpacing.s, AppSpacing.m),
          child: Row(
            children: [
              Expanded(
                child: _RewardColumns(
                  // Narrow columns: «12345%» scales down instead of being clipped.
                  time: FitText(time, style: cellStyle),
                  luck: FitText('${reward.luck}%',
                      alignment: Alignment.centerRight,
                      style: cellStyle.copyWith(
                          color: _luckColor(palette, reward.luck))),
                  amount: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(amount,
                        maxLines: 1,
                        style: cellStyle.copyWith(fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Icon(Icons.chevron_right_rounded,
                  size: 18, color: palette.textTertiary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reward details: time, block, luck, amount; a link to the block if
/// the pool provides an explorer template.
Future<void> _showRewardSheet(
  BuildContext context, {
  required RewardEntry reward,
  required CoinStats coin,
  required String Function(double usd) money,
}) {
  final palette = AppPalette.of(context);
  final url = coin.stats.pool.blockUrl(reward.blockHeight);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: palette.background,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(context.loc.reward_details,
                  style: AppText.title.copyWith(color: palette.textPrimary)),
            ),
            const SizedBox(height: AppSpacing.l),
            SurfaceList(children: [
              for (final (label, value, sub) in [
                (
                  context.loc.time,
                  DateFormat('dd.MM.yyyy HH:mm').format(reward.time.toLocal()),
                  null,
                ),
                (context.loc.block, '${reward.blockHeight}', null),
                (context.loc.luck, '${reward.luck}%', null),
                (
                  coin.symbol,
                  formatCoins(reward.amount),
                  '≈ ${money(coin.toUsd(reward.amount))}',
                ),
              ])
                MergeSemantics(
                  child: MetricRow(
                    label: label,
                    value: value,
                    subValue: sub,
                    valueColor: label == context.loc.luck
                        ? _luckColor(palette, reward.luck)
                        : null,
                  ),
                ),
            ]),
            if (url != null) ...[
              const SizedBox(height: AppSpacing.m),
              TextButton.icon(
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(context.loc.block_in_explorer),
                onPressed: () => launchUrl(Uri.parse(url),
                    mode: LaunchMode.externalApplication),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// «≈ 5 ч», «≈ 3 дн.», «В ближайшую выплату»; with no income, we say so.
/// Beyond a year, the exact number of days means nothing.
String _payoutEta(BuildContext context, Duration? left) {
  if (left == null) return context.loc.payout_no_earnings;
  if (left == Duration.zero) return context.loc.payout_with_next_run;
  if (left > const Duration(days: 365)) return context.loc.payout_over_year;
  if (left < const Duration(hours: 24)) {
    return context.loc.payout_in_hours(
        left.inMinutes < 60 ? 1 : (left.inMinutes / 60).round());
  }
  return context.loc.payout_in_days((left.inHours / 24).round());
}
