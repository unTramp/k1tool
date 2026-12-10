import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/core/startup_step.dart';

// Pre-first-frame steps must not hold the splash screen: otherwise the Android
// window doesn't get focus, and a tap causes an ANR «no focused window».
void main() {
  test('успешный шаг возвращает свой результат', () async {
    final value = await startupStep(() async => 42, fallback: 0, name: 'ok');
    expect(value, 42);
  });

  test('упавший шаг возвращает запасное значение', () async {
    final value = await startupStep<int>(
      () async => throw StateError('нет данных'),
      fallback: 7,
      name: 'fails',
    );
    expect(value, 7);
  });

  test('зависший шаг отпускается по таймауту', () async {
    final watch = Stopwatch()..start();
    final value = await startupStep<int>(
      () => Completer<int>().future, // never completes
      fallback: -1,
      name: 'hangs',
      timeout: const Duration(milliseconds: 50),
    );
    expect(value, -1);
    expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
  });

  test('по умолчанию шаг ждут не дольше 2 с', () {
    expect(startupStepTimeout, lessThanOrEqualTo(const Duration(seconds: 2)));
  });

  test('неизвестная сборка больше любой реальной', () {
    expect(unknownBuild, greaterThan(1000000));
  });
}
