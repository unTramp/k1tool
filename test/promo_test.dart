import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/model/promo.dart';

Map<String, dynamic> _promo([Map<String, dynamic> overrides = const {}]) => {
      'id': 'ks5-2026-10',
      'enabled': true,
      'title': {'ru': 'Скидка на KS5', 'en': 'KS5 sale'},
      'text': {'ru': '-10% по коду K1', 'en': '-10% with code K1'},
      'url': 'https://example.com/ks5',
      'image_url': 'https://example.com/ks5.png',
      ...overrides,
    };

final _now = DateTime.utc(2026, 10, 15, 12);

LocalizedPromo? _show(Map<String, dynamic> json,
        {String platform = 'ios',
        String lang = 'ru',
        DateTime? now,
        Set<String> dismissed = const {}}) =>
    Promo.fromJson(json)!.forUser(
        platform: platform,
        lang: lang,
        now: now ?? _now,
        dismissedIds: dismissed);

void main() {
  test('shown with localized texts', () {
    final promo = _show(_promo())!;
    expect(promo.title, 'Скидка на KS5');
    expect(promo.text, '-10% по коду K1');
    expect(promo.imageUrl, 'https://example.com/ks5.png');
    expect(promo.dismissible, isTrue);
    expect(promo.cta, isNull); // built-in «Подробнее»
    expect(promo.label, isNull); // built-in «Реклама»
  });

  test('language falls back to English', () {
    expect(_show(_promo(), lang: 'de')!.title, 'KS5 sale');
  });

  test('disabled, dismissed, no id or no title → hidden', () {
    expect(_show(_promo({'enabled': false})), isNull);
    expect(_show(_promo(), dismissed: {'ks5-2026-10'}), isNull);
    expect(Promo.fromJson({'enabled': true}), isNull);
    expect(_show(_promo({'title': {}})), isNull);
  });

  test('platform and language targeting', () {
    expect(_show(_promo({'platforms': ['android']}), platform: 'ios'), isNull);
    expect(_show(_promo({'platforms': ['ios']}), platform: 'ios'), isNotNull);
    expect(_show(_promo({'languages': ['en']}), lang: 'ru'), isNull);
    expect(_show(_promo({'languages': ['ru']}), lang: 'ru'), isNotNull);
  });

  test('date window', () {
    final json = _promo({
      'starts_at': '2026-10-01T00:00:00Z',
      'ends_at': '2026-10-31T23:59:59Z',
    });
    expect(_show(json, now: DateTime.utc(2026, 9, 30)), isNull);
    expect(_show(json, now: DateTime.utc(2026, 10, 15)), isNotNull);
    expect(_show(json, now: DateTime.utc(2026, 11, 1)), isNull);
  });

  test('only https links; bad image is dropped, bad url hides the promo', () {
    expect(_show(_promo({'url': 'http://example.com'})), isNull);
    expect(_show(_promo({'image_url': 'ftp://x/y.png'}))!.imageUrl, isNull);
  });

  test('ad label with erid', () {
    expect(_show(_promo({'erid': '2VtzqvXYZ'}), lang: 'ru')!.label,
        'Реклама · erid: 2VtzqvXYZ');
    expect(
        _show(_promo({
          'label': {'en': 'Sponsored'},
          'erid': 'abc'
        }), lang: 'en')!
            .label,
        'Sponsored · erid: abc');
  });
}
