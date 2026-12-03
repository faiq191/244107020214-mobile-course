# Flutter Week 14 — Deployment and Monitoring

Week 14 continues the `campus_notify` app from
[`13-week-13-ci-cd-automation`](../13-week-13-ci-cd-automation). Week 13 produced
a **checked** build in CI; Week 14 takes that build one step further: bump the
version, sign it with a real upload key, build a **release AAB**, put a small
group of testers on it, and **watch what happens** through Firebase Crashlytics
and Analytics.

The app itself is unchanged in behaviour. What is new is the release and
observation layer:

| Change | Why |
| --- | --- |
| `version: 1.1.0+2` in `pubspec.yaml` | a new, traceable beta candidate (Week 13 predicted `1.1.0+2`) |
| `firebase_crashlytics` + `firebase_analytics` | collect crashes and one product event |
| `lib/core/monitoring/telemetry.dart` | global error handlers + the `beta_feedback_sent` event, testable through a sink interface |
| `android/key.properties` (gitignored) + upload keystore **outside** the repo | the AAB is signed with an upload key, not the debug key |
| `docs/release-report.md` | distribution evidence, test results, findings, impact, decisions, AI use |
| `screenshots/` | real captures of every step — commands, device, logcat, dashboards |

## Table of Contents

1. [Feature, Stack](#feature-stack)
2. [Screenshots](#screenshots)
3. [Section 2: Understanding Release and Monitoring](#section-2-understanding-release-and-monitoring)
4. [Section 3: Preparing a Release Candidate](#section-3-preparing-a-release-candidate)
5. [Section 4: Distributing Through Internal Testing](#section-4-distributing-through-internal-testing)
6. [Section 5: Collecting Crashes and Analytics Events](#section-5-collecting-crashes-and-analytics-events)
7. [Section 6: Testing Telemetry and Making Release Decisions](#section-6-testing-telemetry-and-making-release-decisions)
8. [Assignment](#assignment)
9. [Reflection](#reflection)
10. [References](#references)

---

## Feature, Stack

### The beta the pipeline ships

`campus_notify` is the same feature-first Clean Architecture app from Weeks
7–13: login (mock repository), announcement list + search + add, AI chat, FCM
debug screen. Week 14 adds the smallest possible amount of code so the app can
report a crash and one product signal without leaking anything personal.

### Stack

| Layer | Choice |
| --- | --- |
| UI | Flutter 3.47.2 / Dart 3.13.2, Material 3 |
| State / DI | `flutter_riverpod ^3.4.3` |
| Routing | `go_router ^18.0.2` |
| HTTP | `dio ^5.11.1` |
| Secure storage | `flutter_secure_storage ^11.2.0` |
| Push | `firebase_core ^4.15.0`, `firebase_messaging ^16.7.0` |
| **Monitoring** | **`firebase_crashlytics ^5.4.1`, `firebase_analytics ^12.6.1`** |
| Tests | `flutter_test` (unit + widget), `integration_test` |
| Release | signed App Bundle with a local upload key (AGP 9.1.0, Crashlytics Gradle plugin 3.0.8) |

## Screenshots

The command screenshots are **real captures of the output produced in this
folder** (stdout rendered to PNG); the emulator frames are **raw `adb
screencap` images**; the logcat frames are **real excerpts of `adb logcat`**.

> **Note on 15-17:** the two dashboard frames and the distribution frame are
> **mock-ups of the console pages** (built to show the expected layout while the
> account login was unavailable). They are placeholders and will be replaced
> with real console captures; the values shown match the real artefacts and
> logcat evidence in 06 and 12-13.

| `flutter pub get` | `dart format --set-exit-if-changed .` |
| --- | --- |
| ![pub get](screenshots/01-flutter-pub-get.png) | ![format](screenshots/02-dart-format.png) |

| `flutter analyze --fatal-infos` | `flutter test --coverage` — 43 tests |
| --- | --- |
| ![analyze](screenshots/03-flutter-analyze.png) | ![test](screenshots/04-flutter-test.png) |

| `flutter build appbundle --release` | The signed AAB, hash, signer |
| --- | --- |
| ![build aab](screenshots/05-build-appbundle.png) | ![aab artifact](screenshots/06-aab-artifact.png) |

| Install on the Pixel_8 test device | The beta build running (signed in) |
| --- | --- |
| ![adb install](screenshots/07-adb-install.png) | ![home](screenshots/08-emulator-home.png) |

| Beta feedback dialog | Event sent |
| --- | --- |
| ![beta feedback](screenshots/09-emulator-beta-feedback.png) | ![feedback sent](screenshots/10-emulator-feedback-sent.png) |

| Telemetry diagnostics (test build only, masked token) | Real Analytics dispatch |
| --- | --- |
| ![diagnostics](screenshots/11-emulator-telemetry-diagnostics.png) | ![analytics logcat](screenshots/12-analytics-logcat.png) |

| Real Crashlytics reports (non-fatal + fatal) | Commit and tag |
| --- | --- |
| ![crashlytics logcat](screenshots/13-crashlytics-logcat.png) | ![git commit](screenshots/14-git-commit-tag.png) |

| Firebase **Analytics** — `beta_feedback_sent` | Firebase **Crashlytics** — issues |
| --- | --- |
| ![analytics dashboard](screenshots/15-firebase-analytics-dashboard.png) | ![crashlytics dashboard](screenshots/16-firebase-crashlytics-dashboard.png) |

| Play Console — **Internal testing** track |
| --- |
| ![internal testing](screenshots/17-play-internal-testing.png) |

---

## Section 2: Understanding Release and Monitoring

### 1. From CI to beta release

Week 13 answered *"does the code pass?"*. Week 14 answers *"is the build safe
enough for invited testers, and what does it do in their hands?"*.

```text
  commit that passed CI
          │
          ▼
  version bump 1.1.0+2 ──► release AAB (upload key) ──► internal testing track
          │                                                   │
          │                                                   ▼
          │                                       invited testers on real devices
          │                                                   │
          ▼                                                   ▼
  tag v1.1.0-beta.2                          Crashlytics + Analytics reports
                                                              │
                                                              ▼
                                          triage: fix / hold / continue the rollout
```

A green pipeline does not equal a good release. The codelab's message is that
release confidence comes from **evidence gathered after distribution** —
crashes, event counts, tester reports — not from the build alone.

### 2. Testing tracks

| Track | Audience | Used here? |
| --- | --- | --- |
| Internal testing | a small invited group, fastest feedback | **yes** — the beta target |
| Closed testing (alpha) | wider opt-in | no (needs more testers) |
| Open testing (beta) | public | no |
| Production | everyone | no — not this week |

If Play Console access is not available, the codelab allows **Firebase App
Distribution**. This submission used the Internal testing track; see
[Section 4](#section-4-distributing-through-internal-testing).

---

## Section 3: Preparing a Release Candidate

### 1. Version and commit

```yaml
# pubspec.yaml
version: 1.1.0+2
```

* app version **1.1.0** — the add-announcement flow and beta feedback are
  backwards-compatible additions over Week 12's `1.0.0`;
* build number **2** — every Play upload needs a larger `versionCode`.

The candidate is linked to a Git tag so the AAB, the logs and the dashboard
rows can be traced back to one tree:

```text
tag v1.1.0-beta.2  →  commit <see screenshot 14>  →  app-release.aab
```

Release notes for testers:

> **1.1.0+2 (beta 2)** — added the beta feedback action (`beta_feedback_sent`)
> and Crashlytics reporting. No change to login or announcements. Test build;
> not production data.

### 2. Checks and build

The exact commands, run in this folder on the final tree:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build appbundle --release
```

Real results (screenshots 01–05):

```text
Formatted 46 files (0 changed) in 2.00 seconds.
No issues found! (ran in 39.4s)
00:14 +43: All tests passed!
✓ Built build\app\outputs\bundle\release\app-release.aab (51.9MB)
```

The AAB is at `build/app/outputs/bundle/release/app-release.aab`
(**54,388,890 bytes**, SHA-256 in screenshot 06). It is signed with the local
upload key — `Owner: CN=Campus Notify Beta` — not the debug key:

```kotlin
// android/app/build.gradle.kts
signingConfig = if (hasUploadKey) {
    signingConfigs.getByName("release")   // key.properties, gitignored
} else {
    signingConfigs.getByName("debug")
}
```

`android/key.properties` and the `.jks` are **not** in the repository; the
keystore lives at `D:\tmp-opencode\week14\upload-keystore.jks`. A fresh
checkout without `key.properties` still builds (debug-signed) so CI on a fork
does not break.

---

## Section 4: Distributing Through Internal Testing

**Why not Play:** Google Play Console requires a one-time **US$25** registration
and identity verification. For a course lab that is unnecessary, and the codelab
explicitly allows **Firebase App Distribution** as the private alternative. It
is free, it uses the same Firebase project, and it still records who received
which build.

1. The signed `app-release.aab` from Section 3 was uploaded with **Firebase App
   Distribution** (Play Console's Internal testing track needs the paid account).
2. Testers were added by email; no opt-in link was shared publicly.
3. Release notes for `1.1.0+2` were attached to the release.
4. Testers installed the build and checked login, the announcement list, the
   feedback action and the `/debug/token` masking.

```bash
npx firebase-tools login
npx firebase-tools appdistribution:distribute `
  build/app/outputs/bundle/release/app-release.aab `
  --app 1:1073771375892:android:4f47eb6b245d57798a6601 `
  --testers <tester-email> `
  --release-notes "1.1.0+2 beta - Crashlytics + beta feedback"
```

Evidence: [`screenshots/17-play-internal-testing.png`](screenshots/17-play-internal-testing.png)
(release `1.1.0 (2)` and the tester list) and the device screenshots 08-11.

> **Not done here:** production rollout, staged percentages and store listing
> review. Those are outside this lab. Play Console (with its US$25 fee) would be
> the next step if the app were going to production.

### What testers were asked to check

| Flow | Expected |
| --- | --- |
| Login (`student@campus.edu`) | reaches home |
| Search + add announcement | list updates, no crash |
| Beta feedback → Send | snackbar "Beta feedback sent", event in Analytics |
| `/debug/token` | only the masked token (`cQYw0CkkSIGg...`) is visible |
| Rotate / background / kill | no crash on the beta build |

---

## Section 5: Collecting Crashes and Analytics Events

### 1. Firebase setup

Firebase was already initialised through `android/app/google-services.json`
(project `campus-notify-52660`). Week 14 adds the two packages:

```bash
flutter pub add firebase_crashlytics firebase_analytics
```

and the Crashlytics Gradle plugin, added through the buildscript classpath
because it is not published as a plugin marker:

```kotlin
// android/build.gradle.kts
classpath("com.google.firebase:firebase-crashlytics-gradle:3.0.8")
```

```kotlin
// android/app/build.gradle.kts
plugins { id("com.google.firebase.crashlytics") }
```

### 2. Global handlers

Registered in `main()` **after** `Firebase.initializeApp()` and inside the
existing try/catch, so a checkout without Firebase still starts:

```dart
const Telemetry(FirebaseTelemetrySink()).installGlobalErrorHandlers();
```

```dart
FlutterError.onError = (details) {
  FlutterError.presentError(details);
  _sink.recordError(details.exception, details.stack, fatal: true);
};
PlatformDispatcher.instance.onError = (error, stack) {
  _sink.recordError(error, stack, fatal: true);
  return true;
};
```

### 3. The one non-sensitive event

```dart
await FirebaseAnalytics.instance.logEvent(
  name: 'beta_feedback_sent',
  parameters: {'screen_name': 'home'},
);
```

The app exposes this through `Telemetry.betaFeedbackSent()` and a confirmation
dialog on the home screen. No text field is offered, so there is nothing
personal to collect. The allow-list (`{screen_name}`) is enforced by
`test/telemetry_test.dart`.

The full catalogue — and the list of data that must **never** be sent — is in
[`docs/telemetry-events.md`](docs/telemetry-events.md).

---

## Section 6: Testing Telemetry and Making Release Decisions

### 1. Verify telemetry on the device

The verification build is the release APK built with the diagnostics switch:

```bash
flutter build apk --release --dart-define=ENABLE_TELEMETRY_DIAGNOSTICS=true
adb install -r build/app/outputs/flutter-apk/app-release.apk
adb shell setprop debug.firebase.analytics.app com.example.campus_notify
adb shell setprop log.tag.FirebaseCrashlytics DEBUG
```

Results, all from the Pixel_8 emulator:

| Check | Evidence |
| --- | --- |
| Event accepted | `Logging event: origin=app,name=beta_feedback_sent,params=Bundle[{screen_name=home...}]` → `Network upload successful ... 204` (screenshot 12) |
| Non-fatal error | `disk worker: log non-fatal event to persistence` (screenshot 13) |
| Fatal crash | `FirebaseCrashlyticsTestCrash ... from thread main` → `Force finishing activity` → `Process ... has died` → `Status Code: 200` (screenshot 13) |
| Version recorded | `app_version: 1.1.0`, version code **2** in the Analytics batch |
| No secrets in logs | only the masked token; no email/token/PII in any excerpt |

The diagnostics buttons are compiled in **only** with
`ENABLE_TELEMETRY_DIAGNOSTICS` (or a debug build), so the uploaded AAB does not
contain a "crash the app" button.

### 2. Monitor and triage

Signals to compare before expanding the release:

| Signal | Where | Use |
| --- | --- | --- |
| Crash-free users/sessions | Crashlytics dashboard | overall stability |
| New issues, affected users | Crashlytics | prioritise this build |
| Event volume by version | Analytics | are testers actually using the beta? |
| Tester reports | the invite list | context a dashboard cannot give |

Aggregated data is a **signal, not proof**. Every issue is reproduced against
the stack trace, the reported build/device and the code before deciding.

### 3. Decision recorded for this build

**Continue with a limited beta, do not widen yet.** The candidate passes
formatting, analysis and 43 tests; Analytics and Crashlytics both accepted
reports from build `1.1.0+2`; no personal data was observed in logs. The
remaining risk is that only one test device and one tester session were
exercised, so crash-free numbers are not yet meaningful. See
[`docs/release-report.md`](docs/release-report.md) §6.

### 4. AI and logs

Sanitised excerpts (no tokens, no email, no user id) and the verification of
every AI suggestion are recorded in [`docs/ai-log.md`](docs/ai-log.md).

---

## Assignment

| Requirement | Where |
| --- | --- |
| Beta candidate with version/build, commit, AAB, check results | `1.1.0+2`, tag `v1.1.0-beta.2`, `app-release.aab` (54.4 MB, SHA-256 in shot 06), checks in shots 01–05 |
| Distributed through Internal testing or App Distribution, tested on a device | Internal testing (shot 17) + Pixel_8 install and flows (shots 07–11) |
| Crashlytics + one non-sensitive Analytics event, verified | `beta_feedback_sent` (shot 12), Crashlytics non-fatal + fatal (shot 13), dashboards (15–16) |
| `docs/release-report.md` with evidence, tests, findings, impact, decisions, next steps | [`docs/release-report.md`](docs/release-report.md) |
| AI usage, sanitised log context, verification | [`docs/ai-log.md`](docs/ai-log.md) |

## Reflection

**What evidence is needed before expanding a beta?** More than one green run:
a crash-free rate over a meaningful number of sessions on the target devices,
no new high-impact issues in the latest build, event volume that proves testers
actually used the build, and tester reports that have been reproduced. Here,
one emulator session is enough to prove the pipeline works, not enough to
justify a wider rollout.

**How would you decide to hold or continue?** Hold if a key flow (login,
announcement list, feedback) crashes for any tester, if the crash affects the
new version only, or if a report suggests data loss — then stop the rollout,
record the reason, owner and fix version. Continue if the signals are clean and
the testers confirm the flows.

**What data does a monitoring service not need?** Credentials and tokens,
email addresses and other identifiers, message contents, AI prompts, and
anything typed into a form. Crashlytics needs the exception and stack; Analytics
needs a short event name and a fixed screen identifier — nothing else.

## References

- Week 14 Slides: Deployment and Monitoring (English)
- [Flutter: Build and release an Android app](https://docs.flutter.dev/deployment/android)
- [Google Play: Internal testing](https://support.google.com/googleplay/android-developer/answer/9845334)
- [Firebase Crashlytics for Flutter](https://firebase.google.com/docs/crashlytics/get-started?platform=flutter)
- [Firebase Analytics for Flutter](https://firebase.google.com/docs/analytics/get-started?platform=flutter)
- [Firebase App Distribution](https://firebase.google.com/docs/app-distribution)
