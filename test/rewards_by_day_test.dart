import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/coin/rewards_by_day.dart';
import 'package:wallet/model/miner_stats.dart';

RewardEntry _reward(DateTime time, double amount, {int luck = 100}) =>
    RewardEntry(time: time, blockHeight: 1, amount: amount, luck: luck);

void main() {
  final now = DateTime(2026, 11, 9, 16);

  test('groups rewards into today, yesterday and earlier dates', () {
    final days = groupRewardsByDay([
      _reward(DateTime(2026, 11, 9, 15, 24), 0.000001),
      _reward(DateTime(2026, 11, 9, 0, 5), 0.000002),
      _reward(DateTime(2026, 11, 8, 23, 59), 0.00001),
      _reward(DateTime(2026, 11, 6, 12), 0.5),
      _reward(DateTime(2026, 11, 6, 9), 0.25),
    ], now: now);

    expect([
      for (final d in days) d.kind
    ], [
      RewardDayKind.today,
      RewardDayKind.yesterday,
      RewardDayKind.earlier,
    ]);
    expect([for (final d in days) d.entries.length], [2, 1, 2]);
    expect(days.last.day, DateTime(2026, 11, 6));
    expect(days.first.total, closeTo(0.000003, 1e-12));
    expect(days.last.total, 0.75);
  });

  test('keeps the source order inside a day and across days', () {
    final days = groupRewardsByDay([
      _reward(DateTime(2026, 11, 9, 15), 1),
      _reward(DateTime(2026, 11, 9, 14), 2),
    ], now: now);
    expect(days.single.entries.map((e) => e.amount), [1, 2]);
  });

  test('yesterday across a month boundary', () {
    final days = groupRewardsByDay([_reward(DateTime(2026, 10, 31, 22), 1)],
        now: DateTime(2026, 11, 1, 8));
    expect(days.single.kind, RewardDayKind.yesterday);
  });

  test('empty list gives no days', () {
    expect(groupRewardsByDay(const [], now: now), isEmpty);
  });
}
