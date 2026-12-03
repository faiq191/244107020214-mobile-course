import 'package:campus_notify/core/monitoring/telemetry.dart';
import 'package:flutter_test/flutter_test.dart';

/// In-memory sink: records exactly what production would send to Firebase.
class _FakeSink implements TelemetrySink {
  final events = <({String name, Map<String, Object> parameters})>[];
  final errors = <({Object error, bool fatal})>[];
  int crashes = 0;

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) async {
    events.add((name: name, parameters: parameters));
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    bool fatal = false,
  }) async {
    errors.add((error: error, fatal: fatal));
  }

  @override
  void forceCrash() => crashes++;
}

void main() {
  group('Telemetry', () {
    test('sends beta_feedback_sent with only the screen name', () async {
      final sink = _FakeSink();

      await Telemetry(sink).betaFeedbackSent();

      expect(sink.events, hasLength(1));
      expect(sink.events.single.name, 'beta_feedback_sent');
      expect(sink.events.single.parameters, {'screen_name': 'home'});
    });

    test('the beta event payload carries no personal data', () async {
      final sink = _FakeSink();

      await Telemetry(sink).betaFeedbackSent(screenName: 'home');

      final allowedKeys = {Telemetry.screenNameParameter};
      final parameters = sink.events.single.parameters;
      expect(parameters.keys.toSet(), allowedKeys);

      // Guardrail: the allow-list keys must stay short, fixed identifiers.
      for (final value in parameters.values) {
        expect(value.toString().length, lessThan(40));
        expect(value.toString(), isNot(contains('@')));
      }
    });

    test('diagnostic non-fatal error is recorded as non-fatal', () async {
      final sink = _FakeSink();

      await Telemetry(sink).recordDiagnosticError(message: 'synthetic');

      expect(sink.errors.single.fatal, isFalse);
      expect(sink.errors.single.error.toString(), contains('synthetic'));
    });

    test('diagnostic crash asks the sink for a forced crash', () {
      final sink = _FakeSink();

      Telemetry(sink).crashForDiagnostics();

      expect(sink.crashes, 1);
    });
  });
}
