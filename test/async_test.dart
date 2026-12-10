import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/core/async.dart';

void main() {
  test('mapLimited keeps order and never exceeds the limit', () async {
    var running = 0;
    var peak = 0;
    final results = await mapLimited(List.generate(20, (i) => i), 3, (i) async {
      running++;
      peak = running > peak ? running : peak;
      await Future<void>.delayed(Duration(milliseconds: 20 - i));
      running--;
      return i * 2;
    });

    expect(results, List.generate(20, (i) => i * 2));
    expect(peak, 3);
  });

  test('mapLimited on an empty list', () async {
    expect(await mapLimited(<int>[], 8, (i) async => i), isEmpty);
  });
}
