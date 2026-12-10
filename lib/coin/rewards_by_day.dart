import 'package:wallet/model/miner_stats.dart';

/// Which label heads a day in the rewards table.
enum RewardDayKind { today, yesterday, earlier }

/// Rewards for a single calendar day (local time).
class RewardDay {
  const RewardDay(
      {required this.day, required this.kind, required this.entries});

  /// Midnight of this day.
  final DateTime day;
  final RewardDayKind kind;

  /// In the order of the source list (the pool returns newest first).
  final List<RewardEntry> entries;

  /// Total rewards for the day, in coins.
  double get total => entries.fold(0, (sum, e) => sum + e.amount);
}

/// Groups rewards by day: «Сегодня» (Today), «Вчера» (Yesterday), then dates.
/// Days are ordered by first appearance in the list, so the newest stay
/// on top.
List<RewardDay> groupRewardsByDay(List<RewardEntry> rewards, {DateTime? now}) {
  final current = now ?? DateTime.now();
  final today = DateTime(current.year, current.month, current.day);
  final yesterday = DateTime(today.year, today.month, today.day - 1);

  final byDay = <DateTime, List<RewardEntry>>{};
  for (final reward in rewards) {
    final local = reward.time.toLocal();
    final day = DateTime(local.year, local.month, local.day);
    (byDay[day] ??= []).add(reward);
  }
  return [
    for (final MapEntry(key: day, value: entries) in byDay.entries)
      RewardDay(
        day: day,
        kind: day == today
            ? RewardDayKind.today
            : day == yesterday
                ? RewardDayKind.yesterday
                : RewardDayKind.earlier,
        entries: entries,
      ),
  ];
}
