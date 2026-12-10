import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/core/format.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/style/theme.dart';
import 'package:wallet/widgets/widgets.dart';
import 'package:wallet/workers/device_row.dart';
import 'package:wallet/workers/devices.dart';

/// The «Аппараты» (Workers) tab: online/offline summary, per-coin hashrate
/// and a list of all wallet workers, problematic ones first. Data comes from
/// [PortfolioBloc]; the tab makes no requests of its own.
class WorkersPage extends StatefulWidget {
  const WorkersPage({super.key});

  @override
  State<WorkersPage> createState() => _WorkersPageState();
}

class _WorkersPageState extends State<WorkersPage> {
  // Repaint every 30 s: «обновлено N мин назад» and «последняя шара …»
  // must age even when there's no new data.
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return BlocBuilder<PortfolioBloc, PortfolioState>(
      builder: (context, state) {
        final portfolio = state.portfolio;
        final bloc = context.read<PortfolioBloc>();
        // With a large font the freshness label doesn't fit in the header next
        // to the title — move it to the top of the list.
        final largeText = MediaQuery.textScalerOf(context).scale(10) >= 13;
        final freshness = portfolio == null
            ? null
            : _Freshness(
                loadedAt: portfolio.loadedAt,
                stale: state.status == PortfolioStatus.error,
              );
        return Scaffold(
          appBar: AppBar(
            title: Text(context.loc.workers,
                maxLines: 1, overflow: TextOverflow.ellipsis),
            actions: [
              if (freshness != null && !largeText)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.screen),
                  child: Center(child: freshness),
                ),
            ],
            bottom: RefreshBar(active: state.refreshing && portfolio != null),
          ),
          body: switch (state.status) {
            _ when portfolio != null && portfolio.coins.isNotEmpty =>
              RefreshIndicator.adaptive(
                color: palette.accent,
                backgroundColor: palette.surface,
                onRefresh: () => bloc.refresh(full: true),
                child: _WorkersContent(
                  summary: DeviceSummary.of(portfolio),
                  hasError: state.status == PortfolioStatus.error,
                  refreshing: state.refreshing,
                  portfolio: portfolio,
                  freshness: largeText ? freshness : null,
                  onRetry: () =>
                      bloc.add(const PortfolioRefreshRequested(full: true)),
                ),
              ),
            PortfolioStatus.loading ||
            PortfolioStatus.signedOut =>
              const Center(child: CircularProgressIndicator.adaptive()),
            PortfolioStatus.empty => const _NoDevices(),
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

/// «● Обновлено 2 мин назад» in the header; after a failed refresh the dot
/// turns orange.
class _Freshness extends StatelessWidget {
  const _Freshness({required this.loadedAt, required this.stale});

  final DateTime loadedAt;
  final bool stale;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final text = context.loc.devices_updated_ago(context.ago(loadedAt));
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusDot(color: stale ? palette.warning : palette.positive, size: 6),
          const SizedBox(width: 6),
          Flexible(
            child: Text(text,
                style: AppText.caption.copyWith(color: palette.textSecondary)),
          ),
        ],
      ),
    );
  }
}

class _WorkersContent extends StatelessWidget {
  const _WorkersContent({
    required this.summary,
    required this.portfolio,
    required this.hasError,
    required this.refreshing,
    required this.onRetry,
    this.freshness,
  });

  /// Freshness label above the summary, when it didn't fit in the header.
  final Widget? freshness;
  final DeviceSummary summary;
  final Portfolio portfolio;
  final bool hasError;
  final bool refreshing;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    const side = EdgeInsets.symmetric(horizontal: AppSpacing.screen);
    final devices = summary.devices;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: side.copyWith(top: AppSpacing.s),
          sliver: SliverToBoxAdapter(
            child: Reveal(
              visible: hasError,
              child: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.l),
                child: InlineError(
                  message: context.loc.couldnt_refresh,
                  detail: context.loc
                      .last_updated(formatUpdated(portfolio.loadedAt)),
                  actionLabel: context.loc.retry,
                  busy: refreshing,
                  onAction: onRetry,
                ),
              ),
            ),
          ),
        ),
        if (freshness != null)
          SliverPadding(
            padding: side.copyWith(bottom: AppSpacing.m),
            sliver: SliverToBoxAdapter(
              child: Align(alignment: Alignment.centerLeft, child: freshness),
            ),
          ),
        if (devices.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: _NoDevices(),
          )
        else ...[
          SliverPadding(
            padding: side.copyWith(bottom: AppSpacing.xl),
            sliver: SliverToBoxAdapter(child: _SummaryCard(summary: summary)),
          ),
          SliverPadding(
            padding: side.copyWith(bottom: AppSpacing.xxxl),
            sliver: SurfaceSliverList(
              itemCount: devices.length,
              dividerIndent: 35,
              itemBuilder: (context, i) {
                final device = devices[i];
                return DeviceRow(
                  device: device,
                  // Nested route within the tab: "back" returns here.
                  onTap: () => context
                      .push('/workers/coin/${device.coin.poolId}?tab=workers'),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// Summary: «3 из 4 в сети», online/offline bar, per-coin hashrate.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final DeviceSummary summary;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final online = summary.online;
    final offline = summary.offline;

    final Widget pill;
    if (offline > 0) {
      pill = _Pill(
          text: context.loc.devices_offline_pill(offline),
          color: palette.negative);
    } else if (summary.degraded > 0) {
      pill = _Pill(
          text: context.loc.devices_degraded_pill(summary.degraded),
          color: palette.warning);
    } else {
      pill =
          _Pill(text: context.loc.devices_all_online, color: palette.positive);
    }

    return AppSurface(
      radius: AppRadii.large,
      highlight: true,
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.s,
            children: [
              Semantics(
                header: true,
                child: Text(
                  context.loc.devices_summary(online, summary.total),
                  style: AppText.title.copyWith(color: palette.textPrimary),
                ),
              ),
              pill,
            ],
          ),
          const SizedBox(height: AppSpacing.m),
          // Share bar: green — online, red — offline.
          Semantics(
            label: context.loc.devices_bar_semantics(online, offline),
            excludeSemantics: true,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: SizedBox(
                height: 8,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (online > 0)
                      Expanded(
                          flex: online,
                          child: ColoredBox(color: palette.positive)),
                    if (online > 0 && offline > 0) const SizedBox(width: 2),
                    if (offline > 0)
                      Expanded(
                          flex: offline,
                          child: ColoredBox(color: palette.negative)),
                  ],
                ),
              ),
            ),
          ),
          if (summary.hashrates.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.m),
            // Per-coin hashrate: algorithms differ, so it can't be summed.
            Wrap(
              spacing: AppSpacing.l,
              runSpacing: AppSpacing.xs,
              children: [
                for (final coin in summary.hashrates)
                  Text('${coin.label} ${formatHashrate(coin.hashrate)}',
                      style: AppText.caption
                          .copyWith(color: palette.textSecondary)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(AppRadii.badge),
      ),
      child: Text(text,
          style: AppText.caption
              .copyWith(color: color, fontWeight: FontWeight.w600)),
    );
  }
}

/// Empty state: the wallet has no workers. No setup
/// instructions — just a calm explanation.
class _NoDevices extends StatelessWidget {
  const _NoDevices();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.memory_rounded,
      title: context.loc.devices_empty_title,
      message: context.loc.devices_empty_desc,
    );
  }
}
