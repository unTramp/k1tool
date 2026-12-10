import 'dart:math' as math;

import 'package:intl/intl.dart';

/// Currencies shown first in settings.
const popularCurrencies = ['usd', 'rub', 'eur', 'cny', 'gbp', 'try', 'kzt'];

const _currencySymbols = {
  'usd': r'$',
  'rub': '₽',
  'eur': '€',
  'cny': '¥',
  'jpy': '¥',
  'gbp': '£',
  'try': '₺',
  'kzt': '₸',
  'uah': '₴',
  'inr': '₹',
  'krw': '₩',
};

/// Formatters are created once: amounts are formatted in every list row.
final _numberFormats = <String, NumberFormat>{};
NumberFormat _number(String pattern) =>
    _numberFormats[pattern] ??= NumberFormat(pattern, 'en_US');

final _time = DateFormat('HH:mm');
final _dayTime = DateFormat('dd.MM HH:mm');

/// Update time: «14:05» today, «27.09 14:05» if the data is older.
String formatUpdated(DateTime time, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final sameDay = time.year == today.year &&
      time.month == today.month &&
      time.day == today.day;
  return (sameDay ? _time : _dayTime).format(time);
}

class Money {
  Money._();

  static String symbol(String currency) =>
      _currencySymbols[currency] ?? currency.toUpperCase();

  /// Converts a USD amount to [currency] using rates from `/api/pools`.
  static double convert(
          double usd, String currency, Map<String, double> rates) =>
      usd * (rates[currency] ?? (currency == 'usd' ? 1 : 0));

  static String format(double usd, String currency, Map<String, double> rates) {
    final value = convert(usd, currency, rates);
    final sign = value < 0 ? '-' : '';
    final abs = value.abs();
    final String number;
    if (abs > 0 && abs < 0.01) {
      return '< ${symbol(currency)}0.01';
    } else if (abs >= 100000) {
      number = _number('#,##0').format(abs);
    } else {
      number = _number('#,##0.00').format(abs);
    }
    return '$sign${symbol(currency)}${number.replaceAll(',', ' ')}';
  }
}

/// Signed income: «+$1.20». «< $0.01» gets no plus sign — a small amount
/// is clear without it.
String formatEarning(double usd, String currency, Map<String, double> rates) {
  final text = Money.format(usd, currency, rates);
  return usd > 0 && !text.startsWith('<') ? '+$text' : text;
}

/// Coin price: from 1 up — 2 decimals, like exchanges («$6.71»); cheaper —
/// 4 significant digits, otherwise coins at $0.0023 would show «$0.00».
String formatPrice(double usd, String currency, Map<String, double> rates) {
  final value = Money.convert(usd, currency, rates);
  final abs = value.abs();
  final number = abs >= 1 || abs == 0
      ? _number('#,##0.00').format(value)
      // At least two decimals, like amounts: «$0.50», not «$0.5».
      : _number('0.00${'#' * (_decimalsFor(abs, 4) - 2).clamp(0, 8)}')
          .format(value);
  return '${Money.symbol(currency)}${number.replaceAll(',', '\u202F')}';
}

/// How many decimal places a number below one needs to show
/// [significant] significant digits: 0.000408 → 6 for 3 digits. At most 8 —
/// coins have no fractional units beyond that.
int _decimalsFor(double abs, int significant) {
  if (abs >= 1 || abs == 0) return 0;
  final magnitude = (math.log(abs) / math.ln10).floor();
  return (significant - 1 - magnitude).clamp(0, 8);
}

/// Coin amount. From one up — 4 decimals (2 from a thousand): don't round
/// balances more than the pool does. Below one — 4 significant digits without
/// trailing zeros: «0.000408», not «0.00» or «0.000408000».
String formatCoins(double value) {
  final abs = value.abs();
  final String pattern;
  if (abs == 0) {
    pattern = '0';
  } else if (abs >= 1000) {
    pattern = '#,##0.00';
  } else if (abs >= 1) {
    pattern = '#,##0.0000';
  } else {
    pattern = '0.${'#' * _decimalsFor(abs, 4)}';
  }
  final text = _number(pattern).format(value).replaceAll(',', '\u202F');
  // An amount below 1e-8 rounds to zero — no «-0».
  return text == '-0' ? '0' : text;
}

/// Round values from pool settings (payout threshold): no extra zeros —
/// «0.1», «50», «0.005».
String formatRound(double value) =>
    _number('#,##0.######').format(value).replaceAll(',', ' ');

String formatPercent(double value) =>
    '${value > 0 ? '+' : ''}${value.toStringAsFixed(2)}%';

const _hashrateUnits = ['H/s', 'KH/s', 'MH/s', 'GH/s', 'TH/s', 'PH/s', 'EH/s'];

/// Hashrate in H/s → «1.23 TH/s», «533 MH/s», «14.3 PH/s»: 3 significant digits
/// for any unit, so neighboring values read consistently.
String formatHashrate(double hashesPerSecond) {
  var value = hashesPerSecond.abs();
  var unit = 0;
  while (value >= 1000 && unit < _hashrateUnits.length - 1) {
    value /= 1000;
    unit++;
  }
  // 999.7 rounds to «1000» — then it's already the next unit.
  if (double.parse(value.toStringAsPrecision(3)) >= 1000 &&
      unit < _hashrateUnits.length - 1) {
    value /= 1000;
    unit++;
  }
  final digits = value == 0
      ? 0
      : value >= 100
          ? 0
          : value >= 10
              ? 1
              : 2;
  return '${value.toStringAsFixed(digits)} ${_hashrateUnits[unit]}';
}

final _hashrateString =
    RegExp(r'^\s*([\d.,]+)\s*([KMGTPE]?)H/s\s*$', caseSensitive: false);

/// Pool hashrate string («22.396 TH/s», «0 H/s») converted to the
/// [formatHashrate] format. An unrecognized string is returned as is.
String formatHashrateString(String raw) {
  final match = _hashrateString.firstMatch(raw);
  if (match == null) return raw;
  final value = double.tryParse(match.group(1)!.replaceAll(',', ''));
  if (value == null) return raw;
  final power = 'KMGTPE'.indexOf(match.group(2)!.toUpperCase()) + 1;
  return formatHashrate(value * math.pow(1000, power));
}

/// Whether a pool hashrate string is zero (or not parseable as a number).
bool isZeroHashrateString(String raw) {
  final match = _hashrateString.firstMatch(raw);
  if (match == null) return raw.trim() == '-' || raw.trim().isEmpty;
  return (double.tryParse(match.group(1)!.replaceAll(',', '')) ?? 0) == 0;
}

/// Large numbers (network difficulty): 34.62 P.
String formatCompact(double value) {
  const units = ['', 'K', 'M', 'G', 'T', 'P', 'E'];
  var v = value;
  var unit = 0;
  while (v >= 1000 && unit < units.length - 1) {
    v /= 1000;
    unit++;
  }
  return '${v.toStringAsFixed(v >= 100 || unit == 0 ? 0 : 2)} ${units[unit]}'
      .trim();
}

/// Elapsed time as a unit and a count.
({AgoUnit unit, int count}) timeAgo(DateTime time, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(time);
  if (diff.inMinutes < 1) return (unit: AgoUnit.justNow, count: 0);
  if (diff.inHours < 1) return (unit: AgoUnit.minutes, count: diff.inMinutes);
  if (diff.inDays < 1) return (unit: AgoUnit.hours, count: diff.inHours);
  return (unit: AgoUnit.days, count: diff.inDays);
}

enum AgoUnit { justNow, minutes, hours, days }
