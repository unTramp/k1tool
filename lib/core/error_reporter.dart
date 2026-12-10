import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Single entry point for handled errors. For now they aren't sent anywhere:
/// we decided not to ship Sentry (see docs/decisions.md), and the stores list
/// "Data Not Collected". Filtering and scrubbing are already in place.
///
/// How to enable Sentry:
/// 1. add the `sentry_flutter` dependency (9.x, compatible with Kotlin 2);
/// 2. in [run], `SentryFlutter.init(..., appRunner: appRunner)` with
///    `sendDefaultPii = false`, `attachScreenshot = false`,
///    `enableUserInteractionBreadcrumbs = false`,
///    `enablePrintBreadcrumbs = false`, `tracesSampleRate = 0` and
///    `beforeSend` / `beforeBreadcrumb` passing texts through [scrub];
/// 3. in [report], `Sentry.captureException` instead of `debugPrint`;
/// 4. update the privacy answers in the stores (docs/release.md).
class ErrorReporter {
  ErrorReporter._();

  static final _reported = <String>{};

  static final _walletPattern = RegExp(r'Kr[1-9A-HJ-NP-Za-km-z]{25,}');

  /// Strip the wallet address from a string: `Kr…` → `<wallet>`.
  static String scrub(String text) => text.replaceAll(_walletPattern, '<wallet>');

  /// Whether this error from [area] should be reported.
  static bool shouldReport(Object error, {required String area}) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.connectionError:
        case DioExceptionType.cancel:
        case DioExceptionType.unknown:
          return false; // no network or request cancelled
        case DioExceptionType.badCertificate:
          return true;
        case DioExceptionType.badResponse:
          // Per-pool HTTP errors are normal for k1pool (`btc` returns 500
          // for any `Kr…` address); only total failures matter.
          return area != 'miner';
      }
    }
    return true; // parse errors and anything unexpected
  }

  /// Run the app. Error reporting gets wired in here, if it's ever
  /// needed.
  static Future<void> run({required FutureOr<void> Function() appRunner}) async {
    await appRunner();
  }

  /// A handled error. [area] is where it happened (`portfolio`, `miner`,
  /// `pool`, `config`, `demo`), [tags] are details. The same error is
  /// reported at most once per launch.
  static void report(Object error, StackTrace stack,
      {required String area, Map<String, String> tags = const {}}) {
    if (!shouldReport(error, area: area)) return;
    final status = error is DioException ? error.response?.statusCode : null;
    final key = [area, error.runtimeType, status, ...tags.values].join('|');
    if (!_reported.add(key)) return;
    // Debug only: don't write to the device log in release.
    if (kDebugMode) debugPrint(scrub('[$area] $tags $error'));
  }
}
