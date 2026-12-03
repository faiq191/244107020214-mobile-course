# Week 14 — Telemetry catalogue

What the beta build sends to Firebase, why, and what it must never send.
The code lives in [`lib/core/monitoring/telemetry.dart`](../lib/core/monitoring/telemetry.dart).

## 1. Analytics events

| Event | Parameters | Trigger | Why it is useful |
| --- | --- | --- | --- |
| `beta_feedback_sent` | `screen_name` (short, fixed identifier — currently `home`) | The tester confirms "Send beta feedback?" on the home screen | Shows whether invited testers actually use the feedback loop, and from which screen, without collecting the feedback text |

Rules enforced by `test/telemetry_test.dart`:

* The event name is a constant (`Telemetry.betaFeedbackEvent`) so the dashboard
  and the code cannot drift.
* The parameter allow-list is exactly `{screen_name}`; the test fails if any
  other key or a value containing `@` is added.
* No free-text field is offered in the dialog — there is nothing to type, so
  there is nothing personal to leak.

Adding an event requires updating this table **and** the allow-list test in
the same change.

## 2. Crashlytics reports

| Field | Example | Notes |
| --- | --- | --- |
| Exception type + message | `StateError: Synthetic non-fatal from diagnostics screen` | Dart exceptions only; no payloads |
| Stack trace | Dart frames | No local file contents |
| `reason` | `beta_reported` (non-fatal) / `uncaught_on_device` (fatal) | Groups reports in the dashboard |
| `fatal` | `true` / `false` | Set by the global handlers or the diagnostics button |
| Version, build number, device, OS | filled in by the SDK | Used to triage "only on build 1.1.0+2" |

Registered handlers (codelab pattern):

```dart
FlutterError.onError = (details) { ... record ... fatal: true };
PlatformDispatcher.instance.onError = (error, stack) {
  record(error, stack, fatal: true);
  return true;
};
```

## 3. Never sent — to Firebase or to an AI tool

* Access/refresh tokens, API keys, `.env` values, signing material.
* Email addresses, names, student IDs, FCM tokens (the debug screen shows a
  masked token only: first 12 characters).
* Announcement titles/previews typed during testing.
* AI chat prompts or responses (`/ai` feature) — they are user content.
* Full URLs that could embed a token query parameter.
* Keystore passwords or `key.properties` contents.

## 4. Diagnostics build switch

The two test buttons on `/debug/token` are compiled in only when

```bash
--dart-define=ENABLE_TELEMETRY_DIAGNOSTICS=true
```

or when running a debug build (`kDebugMode`). The beta AAB uploaded for
distribution is built **without** the flag, so testers cannot trigger a crash
on purpose. Verified by grepping the release bundle in
[`release-report.md`](release-report.md) §7.

## 5. AI/log handling

Before any log or stack trace is pasted into an AI tool:

1. strip tokens, emails, user IDs, private URLs;
2. replace IDs with placeholders (`<user-id>`);
3. ask for hypotheses *with evidence and reproduction steps*;
4. verify each suggestion against the code, the test suite, and the device
   (recorded in [`ai-log.md`](ai-log.md)).
