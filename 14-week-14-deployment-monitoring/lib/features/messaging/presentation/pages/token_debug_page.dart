import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/messaging/push_service.dart';
import '../../../../core/monitoring/telemetry.dart';
import '../../../../core/monitoring/telemetry_provider.dart';

/// Week 6 Lab 2 debug screen for the FCM token, plus the Week 14 telemetry
/// diagnostics.
///
/// HARD RULE: the token is rendered ONLY through [maskToken]
/// (first 12 characters + '...'). The full token must never appear
/// on screen, in logs, or in report screenshots.
class TokenDebugPage extends ConsumerWidget {
  const TokenDebugPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final token = ref.watch(fcmTokenProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Token debug')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.key, size: 48),
          const SizedBox(height: 16),
          Text(
            'FCM token (masked)',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          SelectableText(
            token == null ? '(no token yet)' : maskToken(token),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontFamily: 'monospace'),
          ),
          const SizedBox(height: 16),
          Text(
            'The full token must never be displayed. Screenshots may only '
            'show this masked version.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          // Week 14: visible only in debug builds or when the APK was built
          // with --dart-define=ENABLE_TELEMETRY_DIAGNOSTICS=true. The
          // distributed beta AAB never contains these buttons.
          if (telemetryDiagnosticsEnabled) ...[
            const Divider(height: 48),
            Text(
              'Telemetry diagnostics (test build only)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('send-test-nonfatal'),
              icon: const Icon(Icons.bug_report_outlined),
              label: const Text('Send synthetic non-fatal error'),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await ref
                    .read(telemetryProvider)
                    .recordDiagnosticError(
                      message: 'Synthetic non-fatal from diagnostics screen',
                    );
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Non-fatal error sent to Crashlytics'),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('trigger-test-crash'),
              icon: const Icon(Icons.dangerous_outlined),
              label: const Text('Trigger test crash (kills the app)'),
              onPressed: () =>
                  ref.read(telemetryProvider).crashForDiagnostics(),
            ),
          ],
        ],
      ),
    );
  }
}
