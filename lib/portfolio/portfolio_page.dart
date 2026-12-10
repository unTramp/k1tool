import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/demo/demo_portfolio.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/pool/cubit/pool_cubit.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/portfolio/portfolio_hud.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/remote_config/promo_banner.dart';
import 'package:wallet/remote_config/update_gate.dart';
import 'package:wallet/widgets/widgets.dart';
import 'package:wallet/widgets/charts.dart';

class PortfolioPage extends StatefulWidget {
  const PortfolioPage({super.key});

  @override
  State<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends State<PortfolioPage>
    with WidgetsBindingObserver {
  late final PortfolioBloc _bloc;
  PoolCubit? _pool;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bloc = context.read<PortfolioBloc>();
    _pool = _maybePool();
    // Auto-refresh while the app is in the foreground. The Portfolio screen
    // lives as long as the app does (a shell tab), so it also runs the pool
    // timer: the app has just one lifecycle.
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _setForeground(lifecycle == null || lifecycle == AppLifecycleState.resumed);
  }

  PoolCubit? _maybePool() {
    try {
      return context.read<PoolCubit>();
    } catch (_) {
      // Some screen tests have no pool cubit.
      return null;
    }
  }

  void _setForeground(bool foreground) {
    _bloc.setForeground(foreground);
    _pool?.setForeground(foreground);
  }

  @override
  void dispose() {
    _setForeground(false);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _setForeground(true);
        _bloc.add(const PortfolioResumed());
      case AppLifecycleState.hidden ||
            AppLifecycleState.paused ||
            AppLifecycleState.detached:
        // No polling in the background: battery and data usage.
        _setForeground(false);
      case AppLifecycleState.inactive:
        // Notification shade, app switcher: the screen is still visible.
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PortfolioBloc, PortfolioState>(
      listenWhen: (previous, current) =>
          current.status == PortfolioStatus.signedOut,
      listener: (context, state) => context.go('/login'),
      builder: (context, state) {
        final portfolio = state.portfolio;
        final bloc = context.read<PortfolioBloc>();
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Flexible(
                  child: Text(context.loc.portfolio,
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                if (isDemoWallet(state.walletId)) ...[
                  const SizedBox(width: AppSpacing.s + 2),
                  const _DemoBadge(),
                ],
              ],
            ),
            bottom: RefreshBar(active: state.refreshing && portfolio != null),
          ),
          body: switch (state.status) {
            _ when portfolio != null && portfolio.coins.isNotEmpty =>
              RefreshIndicator.adaptive(
                color: AppPalette.of(context).accent,
                backgroundColor: AppPalette.of(context).surface,
                // User gesture: full check of all pools (in case there's a new coin).
                onRefresh: () async {
                  await bloc.refresh(full: true);
                  // Brief feedback: the refresh has finished.
                  HapticFeedback.lightImpact();
                },
                child: _PortfolioContent(
                  portfolio: portfolio,
                  hasError: state.status == PortfolioStatus.error,
                  refreshing: state.refreshing,
                  onRetry: () =>
                      bloc.add(const PortfolioRefreshRequested(full: true)),
                ),
              ),
            PortfolioStatus.loading ||
            PortfolioStatus.signedOut =>
              const _PortfolioSkeleton(),
            PortfolioStatus.empty => EmptyState(
                icon: Icons.search_off_rounded,
                title: context.loc.no_activity,
                actionLabel: context.loc.account_change,
                onAction: () => bloc.add(const PortfolioLogoutRequested()),
              ),
            _ => EmptyState(
                icon: Icons.cloud_off_rounded,
                title: context.loc.unable_to_load,
                message: context.loc.unable_to_load_desc,
                actionLabel: context.loc.retry,
                busy: state.refreshing,
                onAction: () =>
                    bloc.add(const PortfolioRefreshRequested(full: true)),
              ),
          },
        );
      },
    );
  }
}

/// «DEMO» badge next to the title: the data isn't real.
class _DemoBadge extends StatelessWidget {
  const _DemoBadge();

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadii.badge),
      ),
      child: Text(
        context.loc.demo_badge,
        style: AppText.caption.copyWith(
          color: palette.accent,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class _PortfolioContent extends StatelessWidget {
  const _PortfolioContent({
    required this.portfolio,
    required this.hasError,
    required this.refreshing,
    required this.onRetry,
  });

  final Portfolio portfolio;
  final bool hasError;
  final bool refreshing;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final currency = context.select((SettingsCubit c) => c.state.currency);
    String money(double usd) => Money.format(usd, currency, portfolio.rates);
    final updated = formatUpdated(portfolio.loadedAt);

    final small = showsIncomeHeadline(portfolio, currency);
    final payouts = isSmallWallet(portfolio, currency);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen, AppSpacing.s, AppSpacing.screen, AppSpacing.xxxl),
      children: [
        Reveal(
          visible: hasError || portfolio.isPartial,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.l),
            child: hasError
                ? InlineError(
                    message: context.loc.couldnt_refresh,
                    detail: context.loc.last_updated(updated),
                    actionLabel: context.loc.retry,
                    busy: refreshing,
                    onAction: onRetry,
                  )
                // Some coins are shown from stale data; say so rather than stay silent.
                : InlineError(
                    message: context.loc.partial_refresh,
                    detail: portfolio.staleCoins
                        .map((id) => portfolio.coin(id)?.symbol ?? id)
                        .join(', '),
                    actionLabel: context.loc.retry,
                    busy: refreshing,
                    onAction: onRetry,
                  ),
          ),
        ),
        // Status and alert go above the money: "is everything working?" at a glance.
        StatusStrip(portfolio: portfolio),
        OfflineAlert(
          portfolio: portfolio,
          onTap: () => context.go('/workers'),
        ),
        // The update banner is a single line; it outranks the ad.
        const SoftUpdateBanner(),
        _BalanceHero(
            portfolio: portfolio,
            money: money,
            currency: currency,
            small: small),
        // Promo goes after the balance card: the HUD stays on the first screen.
        const PromoBanner(),
        if (payouts) UpcomingPayouts(portfolio: portfolio),
        SectionHeader(title: context.loc.coins),
        SurfaceList(
          dividerIndent: 64,
          children: [
            for (final coin in portfolio.coins)
              _CoinRow(coin: coin, money: money),
          ],
        ),
      ],
    );
  }
}

/// Main card. Normal mode (layout A): balance, 24 h income and
/// change vs. yesterday. Small-wallet mode (layout C): average daily income
/// over 7 days and a monthly estimate; the balance is a secondary line.
class _BalanceHero extends StatelessWidget {
  const _BalanceHero({
    required this.portfolio,
    required this.money,
    required this.currency,
    required this.small,
  });

  final Portfolio portfolio;
  final String Function(double usd) money;
  final String currency;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final daily = portfolio.dailyRewardsUsd;
    final balance = portfolio.balanceUsd;
    final average = averageDailyUsd(portfolio);

    final headLabel =
        small ? context.loc.avg_daily_income : context.loc.total_balance;
    final headValue = small ? average : balance;
    String headFormat(double v) => small ? '≈ ${money(v)}' : money(v);
    // Cents are dimmed only for large amounts: at $1.14 the gray part
    // would be the main part of the number.
    final dimFraction =
        Money.convert(headValue, currency, portfolio.rates).abs() >= 1000;

    return AppSurface(
      radius: AppRadii.large,
      highlight: true,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            // The chart aligns with the amount, not the label.
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                // The amount is one phrase for VoiceOver, not «$1 248» and «.60».
                child: Semantics(
                  container: true,
                  label: '$headLabel ${headFormat(headValue)}',
                  excludeSemantics: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(headLabel,
                          style: AppText.label
                              .copyWith(color: palette.textSecondary)),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        // The new amount "counts up" from the previous one; on a currency
                        // or mode change it switches immediately (key).
                        child: AnimatedMoney(
                            key: ValueKey('$currency/$small'),
                            value: headValue,
                            format: headFormat,
                            fractionColor:
                                dimFraction ? null : palette.textPrimary,
                            style: AppText.hero
                                .copyWith(color: palette.textPrimary)),
                      ),
                    ],
                  ),
                ),
              ),
              if (daily.length > 1) ...[
                const SizedBox(width: AppSpacing.l),
                _TrendSparkline(daily: daily),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          small
              ? _SmallWalletFooter(
                  monthly: money(average * 30),
                  balance: money(balance),
                  month: money(portfolio.rewardUsd(RewardPeriod.month)))
              : _EarningsFooter(
                  portfolio: portfolio, money: money, currency: currency),
        ],
      ),
    );
  }
}

/// 24 h income, change vs. yesterday, and 30-day income.
class _EarningsFooter extends StatelessWidget {
  const _EarningsFooter(
      {required this.portfolio, required this.money, required this.currency});

  final Portfolio portfolio;
  final String Function(double usd) money;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final day = portfolio.rewardUsd(RewardPeriod.day);
    final yesterday = portfolio.rewardUsd(RewardPeriod.yesterday);
    final earning = formatEarning(day, currency, portfolio.rates);
    final tiny = earning.startsWith('<');
    // Comparing "last 24 h" with "yesterday": two one-day windows.
    final change =
        !tiny && yesterday > 0 ? (day - yesterday) / yesterday * 100 : null;
    final changeText = change == null
        ? null
        : context.loc.vs_yesterday(
            '${change >= 0 ? '▲' : '▼'} ${change.abs().toStringAsFixed(1)}%');
    final month = money(portfolio.rewardUsd(RewardPeriod.month));

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Semantics(
            container: true,
            label: [
              '${context.loc.earned_24h} $earning',
              if (changeText != null) changeText,
            ].join(', '),
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpacing.s,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  children: [
                    FitText(
                      earning,
                      // «< $0.01» isn't colored: color is for noticeable income.
                      style: AppText.metric.copyWith(
                        color: tiny
                            ? palette.textPrimary
                            : day > 0
                                ? palette.positive
                                : day < 0
                                    ? palette.negative
                                    : palette.textPrimary,
                      ),
                    ),
                    if (changeText != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(changeText,
                            style: AppText.caption.copyWith(
                                color: palette.change(change!),
                                fontWeight: FontWeight.w600)),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(context.loc.earned_24h,
                    style:
                        AppText.caption.copyWith(color: palette.textSecondary)),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.l),
        _HeroMetric(label: context.loc.period_30d, value: month),
      ],
    );
  }
}

/// Small-wallet mode: monthly estimate from 7 days, plus the balance; on
/// the right, actual 30-day income, as in normal mode.
class _SmallWalletFooter extends StatelessWidget {
  const _SmallWalletFooter(
      {required this.monthly, required this.balance, required this.month});

  final String monthly;
  final String balance;
  final String month;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    // As in normal mode: the estimate on the left takes the free space, the
    // 30-day income sits at the right edge. Long amounts scale down (FitText)
    // instead of wrapping mid-number.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FitText(context.loc.per_month_estimate(monthly),
                  style:
                      AppText.bodyStrong.copyWith(color: palette.textPrimary)),
              const SizedBox(height: AppSpacing.xs),
              FitText(context.loc.balance_inline(balance),
                  style:
                      AppText.caption.copyWith(color: palette.textSecondary)),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.l),
        _HeroMetric(label: context.loc.period_30d, value: month),
      ],
    );
  }
}

/// Compact 30-day income trend, a secondary element of the card.
class _TrendSparkline extends StatelessWidget {
  const _TrendSparkline({required this.daily});

  final List<DailyReward> daily;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    // A third of the screen width, but within 96–140 pt: on narrow screens
    // the chart shrinks instead of overlapping the balance amount.
    final width = (MediaQuery.sizeOf(context).width * 0.3).clamp(96.0, 140.0);
    // Period label under the chart: without it, it's unclear whether this is
    // balance, income or price.
    return Semantics(
      label: context.loc.income_trend_30d,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Sparkline(
              height: 40,
              fill: true,
              points: completedDays(
                  [for (final d in daily) (time: d.day, value: d.amount)]),
            ),
            const SizedBox(height: 2),
            Text(context.loc.income_trend_30d,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.micro.copyWith(color: palette.textTertiary)),
          ],
        ),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    // Sits at the right edge of the card, so it's right-aligned.
    // At most 40% of the screen: a huge amount scales down and leaves room
    // for the income on the left.
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // As with income: value on top, label below, so labels line up.
          FitText(value,
              alignment: Alignment.centerRight,
              style: AppText.bodyStrong.copyWith(color: palette.textPrimary)),
          const SizedBox(height: AppSpacing.xs),
          FitText(label,
              alignment: Alignment.centerRight,
              style: AppText.caption.copyWith(color: palette.textSecondary)),
        ],
      ),
    );
  }
}

class _CoinRow extends StatelessWidget {
  const _CoinRow({required this.coin, required this.money});

  final CoinStats coin;
  final String Function(double usd) money;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final stats = coin.stats;

    return InkWell(
      onTap: () => context.push('/coin/${coin.poolId}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.l, vertical: AppSpacing.m + 2),
        child: Row(
          children: [
            CoinAvatar(poolId: coin.poolId, size: 36),
            const SizedBox(width: AppSpacing.m),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // With large text, the percentage wraps under the ticker instead of
                  // overflowing the edge.
                  Wrap(
                    spacing: AppSpacing.s,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        coin.isSolo ? '${coin.symbol} SOLO' : coin.symbol,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.bodyStrong
                            .copyWith(color: palette.textPrimary),
                      ),
                      ChangeBadge(percent: stats.pool.change24h),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    stats.workersTotal > 0
                        ? '${coin.name} · ${context.loc.workers_online_count(stats.workersOnline)}'
                        : coin.name,
                    overflow: TextOverflow.ellipsis,
                    style:
                        AppText.caption.copyWith(color: palette.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.m),
            // Long amounts scale down instead of pushing the ticker out.
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: MoneyText(money(coin.balanceUsd),
                        style: AppText.bodyStrong
                            .copyWith(color: palette.textPrimary)),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(formatCoins(stats.balance),
                        style: AppText.caption
                            .copyWith(color: palette.textSecondary)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PortfolioSkeleton extends StatelessWidget {
  const _PortfolioSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen, AppSpacing.s, AppSpacing.screen, AppSpacing.xxxl),
      children: [
        const AppSurface(
          radius: AppRadii.large,
          highlight: true,
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerBox(width: 180, height: 40),
              SizedBox(height: AppSpacing.s),
              ShimmerBox(width: 100, height: 12),
              SizedBox(height: AppSpacing.xxl),
              ShimmerBox(width: 90, height: 20),
              SizedBox(height: AppSpacing.xl),
              ShimmerBox(height: 64),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xxxl + AppSpacing.m),
        SurfaceList(
          dividerIndent: 64,
          children: [
            for (var i = 0; i < 5; i++)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.l),
                child: Row(
                  children: [
                    ShimmerBox(width: 36, height: 36, radius: 18),
                    SizedBox(width: AppSpacing.m),
                    Expanded(child: ShimmerBox(height: 14)),
                    SizedBox(width: AppSpacing.xxxl),
                    ShimmerBox(width: 64, height: 14),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}
