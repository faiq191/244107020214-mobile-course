# Week 14 — AI usage log

Honest record of where AI was used for this lab, what was shared, and how the
output was verified.

## 1. What was used

| Use | Tool | What was shared | Verified by |
| --- | --- | --- | --- |
| Planning the Week 13 → Week 14 migration and the file layout | AI coding agent in the editor (OpenCode, DeepSeek V4.1 Flash) | the folder layout of this repository; no app data | reading the Week 13 tree, then running the commands below |
| Writing `lib/core/monitoring/telemetry.dart`, the diagnostics screen, the widget changes and the tests | same agent | the existing Week 13 code style and the lab excerpt | `dart format`, `flutter analyze --fatal-infos`, `flutter test` (43 pass), plus a real device run |
| Drafting this documentation | same agent | the real command output and logcat excerpts shown in `screenshots/` | every number/path in the docs was re-read from the actual artefact or log |
| Asking an AI to interpret the sanitised logcat | DeepSeek web service | the sanitised lines only (see §3) | **not available** — the service returned "DeepSeek web token is missing", so the interpretation was done manually |

No AI tool received tokens, email addresses, user ids, keystore material or
private URLs.

## 2. Sanitised log context

The context prepared for analysis (and the lines actually used) contained:

```text
app: campus_notify 1.1.0 (version code 2), Android 17 emulator
event: beta_feedback_sent params={screen_name=home}
upload: Network upload successful with code, uploadAttempted: 204
crashlytics: Handling uncaught exception FirebaseCrashlyticsTestCrash
crashlytics: Sending report through Google DataTransport: <report-id>
crashlytics: Status Code: 200
```

Removed before sharing: the FCM token, the email used on the login screen, the
report IDs, and the full logcat (only the excerpt above was used).

## 3. How AI suggestions were verified

| Suggestion / output | Verification |
| --- | --- |
| Telemetry facade with an injectable sink | `test/telemetry_test.dart` asserts the exact event name and the single allowed parameter |
| Global error handlers after Firebase init | The app starts normally, and the forced crash produced `has died` + `Status Code: 200` in logcat |
| Diagnostics hidden from the release | The AAB is built without `ENABLE_TELEMETRY_DIAGNOSTICS`; the diagnostic rows are behind that flag (screenshot 11 is the test APK) |
| Crashlytics Gradle plugin | First attempt failed to resolve the plugin marker; replaced with the buildscript classpath and the build passed (`screenshots/05`) |
| "The upload was accepted" claim | Checked in logcat (`204` for Analytics, `200` for Crashlytics), not taken on trust |

## 4. Rules applied

1. Never paste a full logcat, token, email or user id into an AI prompt.
2. Ask for hypotheses with evidence and reproduction steps, not for a diagnosis
   to trust blindly.
3. Confirm every claim against the code, the test suite, or the device.
4. Treat AI-written code as a draft: it must pass the same gates (`format`,
   `analyze --fatal-infos`, `test`) as hand-written code.
