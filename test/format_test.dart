import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/core/format.dart';

void main() {
  const rates = {'usd': 1.0, 'rub': 84.5};

  test('formats money in selected currency', () {
    expect(Money.format(12.5, 'usd', rates), '\$12.50');
    expect(Money.format(12.5, 'rub', rates), '₽1\u202F056.25');
    expect(Money.format(0.001, 'usd', rates), '< \$0.01');
    expect(Money.format(-3, 'usd', rates), '-\$3.00');
    expect(Money.format(200000, 'usd', rates), '\$200\u202F000');
  });

  test('unknown currency falls back to its code', () {
    expect(Money.symbol('pln'), 'PLN');
  });

  test('formats coins and hashrate', () {
    expect(formatCoins(9.19823), '9.1982');
    expect(formatCoins(0.02702), '0.02702');
    expect(formatCoins(13258.57649), '13\u202F258.58');
    expect(formatHashrate(14346261570846564), '14.3 PH/s');
    expect(formatHashrate(0), '0 H/s');
    expect(formatPercent(-1.5), '-1.50%');
    expect(formatPercent(3.2), '+3.20%');
  });

  test('time ago and compact numbers', () {
    final now = DateTime(2026, 9, 28, 12);
    expect(timeAgo(now.subtract(const Duration(seconds: 20)), now: now).unit,
        AgoUnit.justNow);
    expect(timeAgo(now.subtract(const Duration(minutes: 5)), now: now),
        (unit: AgoUnit.minutes, count: 5));
    expect(timeAgo(now.subtract(const Duration(hours: 3)), now: now),
        (unit: AgoUnit.hours, count: 3));
    expect(timeAgo(now.subtract(const Duration(days: 2)), now: now),
        (unit: AgoUnit.days, count: 2));
    expect(formatCompact(34623739710608804), '34.62 P');
    expect(formatCompact(512), '512');
  });

  // Price: from 1 up — 2 decimals, cheaper — 4 significant digits (at least 2 decimals).
  test('price: 2 decimals from one unit, significant digits below', () {
    expect(formatPrice(0.0023, 'usd', rates), '\$0.0023');
    expect(formatPrice(0.048123, 'usd', rates), '\$0.04812');
    expect(formatPrice(0.5, 'usd', rates), '\$0.50');
    expect(formatPrice(9.13143, 'usd', rates), '\$9.13');
    expect(formatPrice(6.709, 'usd', rates), '\$6.71');
    expect(formatPrice(0.048, 'rub', rates), '₽4.06');
    expect(formatPrice(65000, 'usd', rates), '\$65\u202F000.00');
  });

  // Coins below one — 4 significant digits: «0.000408», not «0.00».
  test('coins below one keep significant digits', () {
    expect(formatCoins(0.000408), '0.000408');
    expect(formatCoins(0.00040812), '0.0004081');
    expect(formatCoins(0.044940), '0.04494');
    expect(formatCoins(0.1), '0.1');
    expect(formatCoins(0.000001), '0.000001');
    expect(formatCoins(-0.00039), '-0.00039');
    expect(formatCoins(0), '0');
    expect(formatCoins(1e-12), '0');
    expect(formatCoins(196.04635), '196.0463');
  });

  // Hashrate — 3 significant digits in any unit.
  test('hashrate keeps 3 significant digits', () {
    expect(formatHashrate(533.33e6), '533 MH/s');
    expect(formatHashrate(381.16e9), '381 GH/s');
    expect(formatHashrate(22.396e12), '22.4 TH/s');
    expect(formatHashrate(1.2345e12), '1.23 TH/s');
    expect(formatHashrate(999.7e6), '1.00 GH/s');
    expect(formatHashrateString('22.396 TH/s'), '22.4 TH/s');
    expect(formatHashrateString('19.22 PH/s'), '19.2 PH/s');
    expect(formatHashrateString('0 H/s'), '0 H/s');
    expect(formatHashrateString('412.5 Mh/s'), '413 MH/s');
    expect(formatHashrateString('-'), '-');
    expect(isZeroHashrateString('0 H/s'), isTrue);
    expect(isZeroHashrateString('-'), isTrue);
    expect(isZeroHashrateString('1.2 KH/s'), isFalse);
  });

  test('update time: today as HH:mm, older data with the date', () {
    final now = DateTime(2026, 9, 28, 18);
    expect(formatUpdated(DateTime(2026, 9, 28, 9, 5), now: now), '09:05');
    expect(
        formatUpdated(DateTime(2026, 9, 27, 23, 40), now: now), '27.09 23:40');
  });

  test('round values drop trailing zeros', () {
    expect(formatRound(0.1), '0.1');
    expect(formatRound(50), '50');
    expect(formatRound(0.005), '0.005');
    expect(formatRound(2000), '2 000');
  });

  // Edge values: amounts in the billions, a 12-digit rate, long currency
  // codes, hashrate above EH/s. Numbers in full, no exponent or «Infinity».
  group('very large values', () {
    test('money: thousands separated, no cents from 100 000', () {
      expect(Money.format(9754610558, 'usd', rates),
          '\$9\u202F754\u202F610\u202F558');
      expect(Money.format(9754610558, 'rub', rates),
          '₽824\u202F264\u202F592\u202F151');
      expect(Money.format(1e12, 'rub', rates),
          '₽84\u202F500\u202F000\u202F000\u202F000');
      expect(Money.format(-1234567.89, 'usd', rates), '-\$1\u202F234\u202F568');
      expect(Money.format(99999.99, 'usd', rates), '\$99\u202F999.99');
      // Rounding at the boundary — still with kopecks.
      expect(Money.format(99999.999, 'usd', rates), '\$100\u202F000.00');
      expect(Money.format(100000, 'usd', rates), '\$100\u202F000');
      // The thousands separator is non-breaking: the amount doesn't wrap.
      expect(Money.format(9754610558, 'rub', rates), isNot(contains(' ')));
      expect(formatCoins(98765432.1), isNot(contains(' ')));
      expect(
          formatEarning(1e9, 'rub', rates), '+₽84\u202F500\u202F000\u202F000');
      expect(
          formatEarning(-1e9, 'usd', rates), '-\$1\u202F000\u202F000\u202F000');
    });

    test('zeros and amounts below a cent', () {
      expect(Money.format(0, 'usd', rates), '\$0.00');
      expect(Money.format(0.0049, 'usd', rates), '< \$0.01');
      expect(Money.format(0.0001, 'rub', rates), '< ₽0.01');
      // No sign for an amount below one cent.
      expect(Money.format(-0.001, 'usd', rates), '< \$0.01');
      expect(formatEarning(0.001, 'usd', rates), '< \$0.01');
      expect(formatEarning(0, 'usd', rates), '\$0.00');
    });

    test('currencies without a symbol use their code', () {
      const many = {'usd': 1.0, 'vnd': 26000.0, 'idr': 16000.0};
      expect(
          Money.format(1e6, 'vnd', many), 'VND26\u202F000\u202F000\u202F000');
      expect(Money.format(1234.5, 'idr', many), 'IDR19\u202F752\u202F000');
      expect(formatPrice(987654.32, 'vnd', many),
          'VND25\u202F679\u202F012\u202F320.00');
    });

    test('prices and coin amounts', () {
      expect(formatPrice(987654.32, 'usd', rates), '\$987\u202F654.32');
      expect(formatPrice(987654.32, 'rub', rates), '₽83\u202F456\u202F790.04');
      expect(formatCoins(98765432.1), '98\u202F765\u202F432.10');
      expect(formatCoins(9876543210.12), '9\u202F876\u202F543\u202F210.12');
      expect(formatCoins(-1234.5678), '-1\u202F234.57');
      expect(formatCoins(0.00000012), '0.00000012');
      expect(formatRound(100000), '100 000');
      expect(formatPercent(12345.67), '+12345.67%');
      expect(formatPercent(-99.99), '-99.99%');
    });

    test('hashrate stays in EH/s above exa, compact numbers in E', () {
      expect(formatHashrate(987.65e15), '988 PH/s');
      expect(formatHashrate(987.654e18), '988 EH/s');
      expect(formatHashrate(98765.432e18), '98765 EH/s');
      expect(formatHashrateString('98765.432 EH/s'), '98765 EH/s');
      expect(formatHashrateString('1,234.5 PH/s'), '1.23 EH/s');
      expect(formatCompact(1.2345e24), '1234500 E');
      expect(formatCompact(9876543210), '9.88 G');
    });
  });
}
