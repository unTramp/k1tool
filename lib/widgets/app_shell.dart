import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:wallet/core/extensions.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/portfolio/bloc/portfolio_bloc.dart';
import 'package:wallet/settings/cubit/settings_cubit.dart';
import 'package:wallet/style/theme.dart';

/// Bottom navigation: Portfolio · Workers · Pool · Settings.
/// Page-colored background, hairline on top, active tab in the accent color.
/// The Workers icon shows a red counter of offline workers,
/// the Settings icon an accent dot until the tab has been opened
/// (there's a new «О разработчике» section there).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final offline = context.select((PortfolioBloc bloc) => offlineWorkers(
        bloc.state.portfolio?.coins.expand((c) => c.stats.workers)));
    final settingsDot =
        !context.select((SettingsCubit c) => c.state.settingsVisited);
    const settingsIndex = 3;
    final items = [
      (CupertinoIcons.chart_pie, context.loc.portfolio, 0),
      (CupertinoIcons.desktopcomputer, context.loc.workers, offline),
      (CupertinoIcons.cube, context.loc.pool, 0),
      (CupertinoIcons.gear, context.loc.settings, 0),
    ];

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.background,
          border: Border(top: BorderSide(color: palette.hairline, width: 0.5)),
        ),
        child: SafeArea(
          top: false,
          // Like the iOS system tab bar: labels barely grow with Dynamic
          // Type, otherwise they don't fit in 56 pt.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: _NavItem(
                        icon: items[i].$1,
                        label: items[i].$2,
                        badge: items[i].$3,
                        dot: i == settingsIndex && settingsDot,
                        selected: i == navigationShell.currentIndex,
                        onTap: () {
                          if (i == settingsIndex) {
                            context.read<SettingsCubit>().markSettingsVisited();
                          }
                          if (i != navigationShell.currentIndex) {
                            HapticFeedback.selectionClick();
                          }
                          navigationShell.goBranch(
                            i,
                            // Tapping the active tab again scrolls it to the top.
                            initialLocation: i == navigationShell.currentIndex,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
    this.dot = false,
  });

  /// Accent "something new" dot without a number.
  final bool dot;

  /// Number in a red circle on the icon; 0 — no circle.
  final int badge;
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final color = selected ? palette.accentText : palette.textTertiary;
    return Semantics(
      selected: selected,
      button: true,
      // «Аппараты, 2 не в сети» — the counter is read together with the tab.
      label: badge > 0
          ? '$label, ${context.loc.devices_offline_pill(badge)}'
          : dot
              ? '$label, ${context.loc.new_badge}'
              : label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 32,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (dot)
              Badge(
                smallSize: 8,
                backgroundColor: palette.accent,
                offset: const Offset(2, -1),
                child: Icon(icon, size: 23, color: color),
              )
            else
              Badge(
                isLabelVisible: badge > 0,
                label: Text(badge > 99 ? '99+' : '$badge'),
                backgroundColor: palette.negative,
                textColor: Colors.white,
                offset: const Offset(8, -4),
                child: Icon(icon, size: 23, color: color),
              ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              style: DefaultTextStyle.of(context)
                  .style
                  .merge(AppText.micro)
                  .copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
    );
  }
}

/// How many workers are offline; `null` — no data yet.
int offlineWorkers(Iterable<WorkerStat>? workers) =>
    workers?.where((w) => w.offline).length ?? 0;
