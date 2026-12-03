import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Destination for the app's telemetry.
///
/// [Telemetry] depends on this small interface instead of Firebase directly so
/// the rules (event names, allowed parameters, what is never sent) can be
/// unit-tested with a fake and without a Firebase project. Production uses
/// [FirebaseTelemetrySink]; tests use an in-memory fake.
abstract class TelemetrySink {
  Future<void> logEvent(String name, Map<String, Object> parameters);

  Future<void> recordError(Object error, StackTrace? stack, {bool fatal});

  /// Forces a native crash (Crashlytics `crash()`). Test builds only.
  void forceCrash();
}

/// Week 14: Crashlytics + Analytics backed sink.
///
/// Both services are initialised by `Firebase.initializeApp()` in `main()`.
/// Nothing here is ever called with personal data: see
/// `docs/telemetry-events.md` for the allow-list.
class FirebaseTelemetrySink implements TelemetrySink {
  const FirebaseTelemetrySink();

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) {
    return FirebaseAnalytics.instance.logEvent(
      name: name,
      parameters: parameters,
    );
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    bool fatal = false,
  }) {
    return FirebaseCrashlytics.instance.recordError(
      error,
      stack,
      // A fixed reason groups the reports in the Crashlytics dashboard.
      reason: fatal ? 'uncaught_on_device' : 'beta_reported',
      fatal: fatal,
    );
  }

  @override
  void forceCrash() => FirebaseCrashlytics.instance.crash();
}

/// Whether the "developer tools" telemetry buttons may be shown.
///
/// True in debug builds, and in a release build only when it was explicitly
/// produced for testing:
///
/// ```bash
/// flutter build apk --release --dart-define=ENABLE_TELEMETRY_DIAGNOSTICS=true
/// ```
///
/// The distributed beta AAB is built **without** the flag, so a crash button
/// can never ship to testers.
const bool telemetryDiagnosticsEnabled =
    kDebugMode || bool.fromEnvironment('ENABLE_TELEMETRY_DIAGNOSTICS');

/// Thin, testable facade over the telemetry sink (Week 14).
///
/// Responsibilities:
/// 1. install the two global error hooks from the codelab;
/// 2. expose the single, non-sensitive beta event (`beta_feedback_sent`);
/// 3. keep event names and parameters in one place so they cannot drift.
class Telemetry {
  const Telemetry(this._sink);

  final TelemetrySink _sink;

  /// Event name and parameter names are part of the public contract with the
  /// Analytics dashboard, so they live here as constants.
  static const betaFeedbackEvent = 'beta_feedback_sent';
  static const screenNameParameter = 'screen_name';

  /// Registers the two handlers the codelab requires. Call once, right after
  /// `Firebase.initializeApp()` succeeded.
  void installGlobalErrorHandlers() {
    FlutterError.onError = (details) {
      // Keep the red screen / console output in debug builds.
      FlutterError.presentError(details);
      _sink.recordError(details.exception, details.stack, fatal: true);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      _sink.recordError(error, stack, fatal: true);
      return true;
    };
  }

  /// The one Analytics event this lab asks for. `screen_name` is a short,
  /// fixed screen identifier - never a title, email or anything typed by a
  /// tester.
  Future<void> betaFeedbackSent({String screenName = 'home'}) {
    return _sink.logEvent(betaFeedbackEvent, {screenNameParameter: screenName});
  }

  /// Used by the debug-only diagnostics screen to prove Crashlytics receives
  /// a report. Never called from ordinary user flows.
  Future<void> recordDiagnosticError({
    required String message,
    bool fatal = false,
  }) {
    return _sink.recordError(
      StateError(message),
      StackTrace.current,
      fatal: fatal,
    );
  }

  /// Sends a real native crash through Crashlytics. Used only by the debug /
  /// `ENABLE_TELEMETRY_DIAGNOSTICS` build.
  void crashForDiagnostics() => _sink.forceCrash();
}
