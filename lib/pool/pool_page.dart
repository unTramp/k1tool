import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/model/pool_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/pool/cubit/pool_cubit.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/widgets.dart';
import 'package:wallet/widgets/charts.dart';

final _groupedFormat = NumberFormat.decimalPattern('en_US');
String _grouped(int value) => _groupedFormat.format(value).replaceAll(',', ' ');

class PoolPage extends StatefulWidget {
  const PoolPage({super.key});

  @override
  State<PoolPage> createState() => _PoolPageState();
}

class _PoolPageState extends State<PoolPage> {
  /// Content scrolled under the pinned selector: the selector shows a line.
  bool _scrolled = false;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      final scrolled = notification.metrics.pixels > 0.5;
      if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    }
    return false;
  }

  List<String> _poolIds(PortfolioState state) =>
      [for (final c in state.portfolio?.coins ?? const <CoinStats>[]) c.poolId];

  @override
  void initState() {
    super.initState();
    // First visit to the tab: select the first portfolio coin.
    context
        .read<PoolCubit>()
        .syncWithCoins(_poolIds(context.read<PortfolioBloc>().state));
  }

  @override
  Widget build(BuildContext context) {
    final coins = context.select(
        (PortfolioBloc b) => b.state.portfolio?.coins ?? const <CoinStats>[]);
    // The portfolio is still loading: no coins yet, but it isn't "no activity".
    final portfolioLoading = context.select((PortfolioBloc b) =>
        b.state.status == PortfolioStatus.loading ||
        (b.state.refreshing && b.state.portfolio == null));
    final state = context.watch<PoolCubit>().state;
    final palette = AppPalette.of(context);

    final stats = state.stats;
    final shown = stats != null && stats.poolId == state.poolId ? stats : null;
    CoinStats? coin;
    for (final c in coins) {
      if (c.poolId == state.poolId) coin = c;
    }
    return MultiBlocListener(
      listeners: [
        BlocListener<PortfolioBloc, PortfolioState>(
          listenWhen: (previous, current) =>
              !listEquals(_poolIds(previous), _poolIds(current)),
          listener: (context, portfolio) =>
              context.read<PoolCubit>().syncWithCoins(_poolIds(portfolio)),
        ),
        // Different coin: the list starts from the top, the line under the selector
        // disappears.
        BlocListener<PoolCubit, PoolState>(
          listenWhen: (previous, current) => previous.poolId != current.poolId,
          listener: (context, _) {
            if (_scrolled) setState(() => _scrolled = false);
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: _PoolTitle(stats: shown),
          bottom: RefreshBar(active: state.refreshing && stats != null),
        ),
        body: coins.isEmpty
            ? portfolioLoading
                ? const _PoolSkeleton()
                : EmptyState(
                    icon: Icons.hub_outlined, title: context.loc.no_activity)
            : Column(
                children: [
                  _CoinSelector(
                      coins: coins,
                      selected: state.poolId,
                      scrolledUnder: _scrolled),
                  Expanded(
                    child: NotificationListener<ScrollNotification>(
                      onNotification: _onScroll,
                      child: switch (state.status) {
                        _ when shown != null => RefreshIndicator.adaptive(
                            color: palette.accent,
                            backgroundColor: palette.surface,
                            onRefresh: context.read<PoolCubit>().refresh,
                            child: _PoolContent(
                              key: ValueKey(shown.poolId),
                              stats: shown,
                              coin: coin,
                              hasError: state.status == PoolStatus.error,
                              refreshing: state.refreshing,
                            ),
                          ),
                        PoolStatus.error => EmptyState(
                            icon: Icons.cloud_off_rounded,
                            title: context.loc.unable_to_load,
                            message: context.loc.unable_to_load_desc,
                            actionLabel: context.loc.retry,
                            busy: state.refreshing,
                            onAction: context.read<PoolCubit>().refresh,
                          ),
                        _ => const _PoolSkeleton(),
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Tab header: «Пул», with the coin, payout type and fee below it.
/// This data barely changes; a subtitle in the header is enough.
class _PoolTitle extends StatelessWidget {
  const _PoolTitle({required this.stats});

  final PoolStats? stats;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final stats = this.stats;
    if (stats == null) return Text(context.loc.pool);
    final fee = context.loc.pool_fee_short('${_trimZero(stats.fee)}%');
    final parts = [
      stats.symbol,
      if (stats.rewardType.isNotEmpty) stats.rewardType,
      fee,
    ];
    // Fixed-height header: large text is capped, as in the iOS
    // navigation bar; the rest is truncated with an ellipsis.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.loc.pool, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            parts.join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            semanticsLabel: [
              stats.symbol,
              if (stats.rewardType.isNotEmpty)
                '${context.loc.reward_type} ${stats.rewardType}',
              fee,
            ].join(', '),
            style: AppText.caption.copyWith(color: palette.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _CoinSelector extends StatelessWidget {
  const _CoinSelector(
      {required this.coins,
      required this.selected,
      required this.scrolledUnder});

  final List<CoinStats> coins;
  final String? selected;

  /// Content scrolled under the selector: a hairline shows at the bottom.
  final bool scrolledUnder;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    // The pinned bar has its own background: list rows slide under it
    // instead of being cut off raggedly at a transparent edge.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: 52,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: scrolledUnder ? palette.hairline : Colors.transparent,
            width: 0.5,
          ),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.s),
        itemCount: coins.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.s),
        itemBuilder: (context, index) {
          final coin = coins[index];
          final isSelected = coin.poolId == selected;
          // One phrase for VoiceOver: «ETC, выбрано, кнопка».
          return MergeSemantics(
            child: Semantics(
              button: true,
              selected: isSelected,
              inMutuallyExclusiveGroup: true,
              child: GestureDetector(
                onTap: isSelected
                    ? null
                    : () {
                        HapticFeedback.selectionClick();
                        context.read<PoolCubit>().select(coin.poolId);
                      },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.s, 0, AppSpacing.m, 0),
                  decoration: BoxDecoration(
                    color: isSelected ? palette.elevated : palette.surface,
                    borderRadius: BorderRadius.circular(AppRadii.button),
                    border: Border.all(
                      color: isSelected
                          ? palette.accent.withValues(alpha: 0.6)
                          : Colors.transparent,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                          child: CoinAvatar(poolId: coin.poolId, size: 22)),
                      const SizedBox(width: AppSpacing.s),
                      Text(
                        coin.isSolo ? '${coin.symbol} SOLO' : coin.symbol,
                        // Bar height is fixed: no growth beyond ×1.6.
                        textScaler: MediaQuery.textScalerOf(context)
                            .clamp(maxScaleFactor: 1.6),
                        style: AppText.label.copyWith(
                          fontWeight: FontWeight.w600,
                          color: isSelected
                              ? palette.textPrimary
                              : palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PoolContent extends StatelessWidget {
  const _PoolContent({
    super.key,
    required this.stats,
    required this.coin,
    required this.hasError,
    required this.refreshing,
  });

  final PoolStats stats;
  final CoinStats? coin;
  final bool hasError;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen, AppSpacing.m, AppSpacing.screen, AppSpacing.xxxl),
      children: [
        Reveal(
          visible: hasError,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.l),
            child: InlineError(
              message: context.loc.couldnt_refresh,
              actionLabel: context.loc.retry,
              busy: refreshing,
              onAction: context.read<PoolCubit>().refresh,
            ),
          ),
        ),
        PoolYouCard(stats: stats, coin: coin),
        if (stats.hashrateChart.length > 1) ...[
          SectionHeader(title: context.loc.pool_hashrate_5d),
          AppSurface(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.s, AppSpacing.l, AppSpacing.s, AppSpacing.s),
            child: HashrateChart(
              points: [
                for (final point in stats.hashrateChart)
                  (time: point.time, value: point.hashrate),
              ],
              formatValue: formatHashrate,
            ),
          ),
        ],
        if (stats.luck.isNotEmpty) ...[
          SectionHeader(
            title: context.loc.pool_luck,
            trailing: Text(context.loc.effort),
          ),
          _LuckList(luck: stats.luck),
        ],
        if (stats.recentBlocks.isNotEmpty) ...[
          SectionHeader(title: context.loc.last_blocks),
          _BlocksList(stats: stats),
        ],
        // Nearly static data is rarely opened, so it's collapsed by default.
        _Collapsible(
          title: context.loc.pool_about,
          child: SurfaceList(
            children: [
              _row(context.loc.blocks_found, _grouped(stats.blocksFound)),
              _row(context.loc.pool_fee, '${_trimZero(stats.fee)}%'),
              _row(context.loc.reward_type,
                  stats.rewardType.isEmpty ? '—' : stats.rewardType),
            ],
          ),
        ),
        _Collapsible(
          title: context.loc.network,
          child: SurfaceList(
            children: [
              _row(context.loc.network_hashrate,
                  formatHashrateString(stats.networkHashrateStr)),
              _row(context.loc.net_difficulty,
                  formatCompact(stats.networkDifficulty)),
              _row(context.loc.block_height, _grouped(stats.networkBlock)),
              _row(
                context.loc.block_time,
                context.loc.seconds_short(stats.blockTime
                    .toStringAsFixed(stats.blockTime < 10 ? 1 : 0)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A "label — value" row as one phrase for VoiceOver.
Widget _row(String label, String value) =>
    MergeSemantics(child: MetricRow(label: label, value: value));

/// 0.5 → «0.5», 1.0 → «1».
String _trimZero(double value) => value == value.roundToDouble()
    ? value.toStringAsFixed(0)
    : value.toString();

/// Percentage share, three significant digits: «12.3%», «0.00179%».
String formatPoolShare(double percent) {
  if (percent >= 100) return '100%';
  if (percent < 0.0001) return '< 0.0001%';
  final digits = (2 - (math.log(percent) / math.ln10).floor()).clamp(0, 6);
  return '${percent.toStringAsFixed(digits)}%';
}

/// «Вы в пуле» card: your hashrate and pool share, pool luck and a summary
/// on one line (pool hashrate, miners, last block).
class PoolYouCard extends StatelessWidget {
  const PoolYouCard({super.key, required this.stats, required this.coin});

  final PoolStats stats;

  /// Portfolio coin for the selected pool; `null` if it's not in the portfolio.
  final CoinStats? coin;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final loc = context.loc;
    final miner = coin?.stats;
    final userHashrate = miner?.currentHashrate ?? 0;
    final active =
        miner != null && (miner.workersOnline > 0 || userHashrate > 0);
    final share = active ? stats.sharePercent(userHashrate) : null;
    final luck = stats.headlineLuck;
    final lastBlock = stats.lastBlockFound;

    final String hashrate;
    if (!active) {
      hashrate = '';
    } else if (miner.curHashrateStr.isNotEmpty &&
        miner.curHashrateStr != '-' &&
        !miner.curHashrateStr.startsWith('0 ')) {
      hashrate = formatHashrateString(miner.curHashrateStr);
    } else {
      hashrate = formatHashrate(userHashrate);
    }
    final secondary = AppText.caption.copyWith(color: palette.textSecondary);

    return AppSurface(
      highlight: true,
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Full width: the luck badge is pinned right; with large text it
          // wraps under the label.
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.m,
              runSpacing: AppSpacing.xs,
              children: [
                Text(loc.pool_your_hashrate,
                    style:
                        AppText.label.copyWith(color: palette.textSecondary)),
                if (luck != null) _LuckPill(luck: luck),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          if (active)
            Semantics(
              container: true,
              label: [
                '${loc.pool_your_hashrate}: $hashrate',
                if (share != null)
                  loc.pool_share_semantics(formatPoolShare(share)),
              ].join(', '),
              excludeSemantics: true,
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: AppSpacing.m,
                children: [
                  Text(hashrate,
                      style:
                          AppText.primary.copyWith(color: palette.textPrimary)),
                  if (share != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: Text(loc.pool_share(formatPoolShare(share)),
                          style: AppText.label
                              .copyWith(color: palette.textSecondary)),
                    ),
                ],
              ),
            )
          else
            // No devices: a calm line instead of zeros.
            Text(
              miner != null && miner.workersTotal > 0
                  ? loc.pool_devices_offline(coin!.symbol)
                  : loc.pool_no_devices(coin?.symbol ?? stats.symbol),
              style: AppText.body.copyWith(color: palette.textSecondary),
            ),
          const SizedBox(height: AppSpacing.m),
          Wrap(
            spacing: AppSpacing.s,
            runSpacing: 2,
            children: [
              for (final (i, part) in [
                (
                  loc.pool_summary_hashrate(
                      formatHashrateString(stats.poolHashrateStr)),
                  '${loc.pool_hashrate}: '
                      '${formatHashrateString(stats.poolHashrateStr)}'
                ),
                (
                  loc.pool_miners_count(stats.minersTotal),
                  '${loc.miners_online}: ${stats.minersTotal}'
                ),
                if (lastBlock != null)
                  (
                    loc.pool_last_block_short(context.ago(lastBlock)),
                    '${loc.last_block}: ${context.ago(lastBlock)}'
                  ),
              ].indexed) ...[
                if (i > 0) ExcludeSemantics(child: Text('·', style: secondary)),
                Semantics(
                  container: true,
                  label: part.$2,
                  excludeSemantics: true,
                  child: Text(part.$1, style: secondary),
                ),
              ],
            ],
          ),
          if (luck != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(loc.pool_luck_hint,
                style: AppText.caption.copyWith(color: palette.textTertiary)),
          ],
        ],
      ),
    );
  }
}

/// «Удача 108%» badge: ≤ 100% is green, above is a warning.
class _LuckPill extends StatelessWidget {
  const _LuckPill({required this.luck});

  final PoolLuck luck;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = luck.isLucky ? palette.positive : palette.warning;
    final text = context.loc.pool_luck_pill(luck.effortPercent);
    return Semantics(
      container: true,
      label:
          '$text, ${luck.isLucky ? context.loc.pool_luck_lucky : context.loc.pool_luck_unlucky}',
      excludeSemantics: true,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: AppSpacing.s, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(AppRadii.badge),
        ),
        child: Text(text,
            style: AppText.caption
                .copyWith(color: color, fontWeight: FontWeight.w600)),
      ),
    );
  }
}

/// Collapsible section: a header button with a chevron, content below it.
class _Collapsible extends StatefulWidget {
  const _Collapsible({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  State<_Collapsible> createState() => _CollapsibleState();
}

class _CollapsibleState extends State<_Collapsible> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.m),
          child: Semantics(
            button: true,
            expanded: _open,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadii.button),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _open = !_open);
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 4, vertical: AppSpacing.s),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(widget.title,
                            style: AppText.section
                                .copyWith(color: palette.textPrimary)),
                      ),
                      ExcludeSemantics(
                        child: AnimatedRotation(
                          turns: _open ? 0.5 : 0,
                          duration: AppMotion.standard,
                          child: Icon(Icons.keyboard_arrow_down_rounded,
                              color: palette.textTertiary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Reveal(
          visible: _open,
          child: Padding(
            padding: const EdgeInsets.only(top: AppSpacing.s),
            child: widget.child,
          ),
        ),
      ],
    );
  }
}

class _LuckList extends StatelessWidget {
  const _LuckList({required this.luck});

  final List<PoolLuck> luck;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final loc = context.loc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SurfaceList(
          children: [
            for (final item in luck)
              Semantics(
                container: true,
                label: '${loc.last_blocks_count(item.blocks)}: '
                    '${loc.effort} ${item.effortPercent}%, '
                    '${item.isLucky ? loc.pool_luck_lucky : loc.pool_luck_unlucky}',
                excludeSemantics: true,
                child: MetricRow(
                  label: loc.last_blocks_count(item.blocks),
                  value: '${item.effortPercent}%',
                  valueColor: item.isLucky ? palette.positive : palette.warning,
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, AppSpacing.s, 4, 0),
          child: Text(loc.pool_luck_hint,
              style: AppText.caption.copyWith(color: palette.textTertiary)),
        ),
      ],
    );
  }
}

class _BlocksList extends StatelessWidget {
  const _BlocksList({required this.stats});

  final PoolStats stats;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return SurfaceList(
      dividerIndent: 35,
      children: [
        for (final block in stats.recentBlocks)
          MergeSemantics(
            child: InkWell(
              onTap: stats.blockUrl(block) == null
                  ? null
                  : () => launchUrl(Uri.parse(stats.blockUrl(block)!),
                      mode: LaunchMode.externalApplication),
              child: MetricRow(
                leading: StatusDot(
                  color: block.orphan
                      ? palette.negative
                      : block.confirmed
                          ? palette.positive
                          : palette.warning,
                ),
                label: '#${block.height}',
                fitLabel: true,
                subLabel:
                    '${context.ago(block.time)} · ${block.orphan ? context.loc.status_orphan : block.confirmed ? context.loc.status_confirmed : context.loc.status_immature}',
                value: block.reward > 0
                    ? '${formatCoins(block.reward)} ${stats.symbol}'
                    : '—',
              ),
            ),
          ),
      ],
    );
  }
}

class _PoolSkeleton extends StatelessWidget {
  const _PoolSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen, AppSpacing.m, AppSpacing.screen, AppSpacing.xxxl),
      children: [
        for (var block = 0; block < 3; block++) ...[
          SurfaceList(
            children: [
              for (var i = 0; i < 3; i++)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.l),
                  child: Row(
                    children: [
                      Expanded(child: ShimmerBox(height: 14)),
                      SizedBox(width: 60),
                      ShimmerBox(width: 80, height: 14),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
      ],
    );
  }
}
