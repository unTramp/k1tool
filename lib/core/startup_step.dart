import 'dart:async';

import 'package:wallet/core/error_reporter.dart';

/// How long to wait for a single startup step before the first frame.
///
/// Until Dart draws the first frame, Android doesn't draw the app window
/// (FlutterActivity holds it for the splash screen), and the window has no focus.
/// A tap during that time yields an ANR after 5 s: "Input dispatching timed out …
/// does not have a focused window", with an idle main thread in the
/// trace. So the steps before `runApp` must neither hang nor crash.
const startupStepTimeout = Duration(seconds: 2);

/// Build number used if it couldn't be read at startup: higher than any
/// real one, so the remote config doesn't demand an update by mistake.
const unknownBuild = 1 << 30;

/// Run an optional startup step: on error, or if it takes longer than
/// [timeout], return [fallback] and log the error instead of keeping
/// the splash screen up forever.
Future<T> startupStep<T>(
  Future<T> Function() step, {
  required T fallback,
  required String name,
  Duration timeout = startupStepTimeout,
}) async {
  try {
    return await step().timeout(timeout);
  } catch (e, stack) {
    ErrorReporter.report(e, stack, area: 'startup', tags: {'step': name});
    return fallback;
  }
}
