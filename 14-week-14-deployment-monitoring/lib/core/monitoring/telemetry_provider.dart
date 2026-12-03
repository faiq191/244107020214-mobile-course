import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'telemetry.dart';

/// The app-wide telemetry facade.
///
/// Widget tests override this provider with an in-memory [TelemetrySink], so a
/// tap on "Beta feedback" can be asserted without Firebase running.
final telemetryProvider = Provider<Telemetry>(
  (ref) => const Telemetry(FirebaseTelemetrySink()),
);
