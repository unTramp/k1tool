import 'package:wallet/core/format.dart';
import 'package:wallet/l10n/gen/app_localizations.dart';
import 'package:wallet/model/miner_stats.dart';
import 'package:wallet/model/portfolio.dart';
import 'package:wallet/widgets/charts.dart';

/// Snapshot for the home screen widget (iOS WidgetKit, Android AppWidget).
///
/// All amounts and labels are ready strings: Swift and Kotlin compute nothing,
/// so the widget numbers match the app. The snapshot has no theme:
/// widgets follow the device theme, like other widgets on the screen.
/// Format: JSON, key [storageKey] in the App Group (iOS) or
/// `HomeWidgetPreferences` (Android).
class HomeWidgetSnapshot {
  HomeWidgetSnapshot._();

  /// Format version: the widget ignores a snapshot with an unknown version.
  static const version = 1;

  static const storageKey = 'snapshot';

  /// How many coins the medium widget shows.
  static const maxCoins = 3;

  /// No wallet selected: the widget asks to sign in.
  static Map<String, Object?> signedOut({required AppLocalizations loc}) => {
        'v': version,
        'state': 'signedOut',
        'message': loc.widget_sign_in,
      };

  static Map<String, Object?> fromPortfolio(
    Portfolio portfolio, {
    required String currency,
    required AppLocalizations loc,
    required bool demo,
  }) {
    String money(double usd) => Money.format(usd, currency, portfolio.rates);
    final day = portfolio.rewardUsd(RewardPeriod.day);
    final dayText = formatEarning(day, currency, portfolio.rates);
    return {
      'v': version,
      'state': 'portfolio',
      'demo': demo,
      'demoLabel': loc.demo_badge,
      'balanceLabel': loc.total_balance,
      'balance': money(portfolio.balanceUsd),
      'day': dayText,
      // As on the balance card: «< $0.01» isn't colored.
      'dayTone': dayText.startsWith('<')
          ? 'neutral'
          : day > 0
              ? 'positive'
              : day < 0
                  ? 'negative'
                  : 'neutral',
      'dayLabel': loc.earned_24h,
      'month': money(portfolio.rewardUsd(RewardPeriod.month)),
      'monthLabel': loc.period_30d,
      'workersLabel': loc.workers,
      'workersOnline': portfolio.workersOnline,
      'workersTotal': portfolio.workersTotal,
      'workersTone':
          workersTone(portfolio.workersOnline, portfolio.workersTotal),
      'updated': loc.updated_at(formatUpdated(portfolio.loadedAt)),
      // Without a label, for the small widget: «14:20» or «27.09 14:20».
      'updatedTime': formatUpdated(portfolio.loadedAt),
      'updatedAt': portfolio.loadedAt.millisecondsSinceEpoch,
      'coins': [
        for (final coin in portfolio.coins.take(maxCoins))
          {'symbol': coin.symbol, 'value': money(coin.balanceUsd)},
      ],
      'trend': trend(portfolio),
    };
  }

  /// 30-day sparkline points — the same as on the balance card
  /// (completed days, smoothing). The widget only cares about the line shape.
  static List<double> trend(Portfolio portfolio, {DateTime? now}) => [
        for (final point in smoothed(completedDays([
          for (final day in portfolio.dailyRewardsUsd)
            (time: day.day, value: day.amount),
        ], now: now)))
          double.parse(point.value.toStringAsFixed(6)),
      ];

  /// Dot color for the worker counter — same as `WorkersBadge.dotColor`.
  static String workersTone(int online, int total) {
    if (total <= 0) return 'neutral';
    if (online >= total) return 'positive';
    if (online == 0) return 'negative';
    return 'warning';
  }
}
