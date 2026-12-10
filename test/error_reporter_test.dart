import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wallet/core/error_reporter.dart';

DioException _dio(DioExceptionType type, {int? status}) => DioException(
      requestOptions: RequestOptions(
          path: '/miner/kaspa/KrTestWa11etAddressXXXXXXXXXXXXXXXX'),
      type: type,
      response: status == null
          ? null
          : Response(
              requestOptions: RequestOptions(path: '/'), statusCode: status),
    );

void main() {
  test('wallet addresses are removed from anything sent', () {
    expect(
      ErrorReporter.scrub(
          'GET https://ru.k1pool.com/api/miner/kaspa/KrTestWa11etAddressXXXXXXXXXXXXXXXX failed'),
      'GET https://ru.k1pool.com/api/miner/kaspa/<wallet> failed',
    );
    expect(ErrorReporter.scrub('no wallet here'), 'no wallet here');
  });

  test('offline and timeouts are not reported', () {
    for (final type in [
      DioExceptionType.connectionError,
      DioExceptionType.connectionTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.cancel,
      DioExceptionType.unknown,
    ]) {
      expect(ErrorReporter.shouldReport(_dio(type), area: 'portfolio'), isFalse,
          reason: '$type');
    }
  });

  test('server errors: reported for whole requests, not per coin', () {
    final e500 = _dio(DioExceptionType.badResponse, status: 500);
    expect(ErrorReporter.shouldReport(e500, area: 'portfolio'), isTrue);
    expect(ErrorReporter.shouldReport(e500, area: 'pool'), isTrue);
    expect(ErrorReporter.shouldReport(e500, area: 'miner'), isFalse);
  });

  test('unexpected responses are always reported', () {
    expect(
        ErrorReporter.shouldReport(const FormatException('bad'), area: 'miner'),
        isTrue);
    expect(
        ErrorReporter.shouldReport(TypeError(), area: 'config'), isTrue);
  });

  test('report is a no-op without Sentry (debug, tests)', () {
    expect(
        () => ErrorReporter.report(StateError('x'), StackTrace.current,
            area: 'portfolio'),
        returnsNormally);
  });
}
