# Week 14 â€” Beta Release Report

`campus_notify` **1.1.0+2** (beta 2) â€” release candidate, distribution evidence,
device results, findings and the decision for the next step.

Related: [`telemetry-events.md`](telemetry-events.md),
[`ai-log.md`](ai-log.md), [`../README.md`](../README.md).

## 1. Release candidate

| Field | Value |
| --- | --- |
| App / version | `campus_notify` **1.1.0** |
| Build number | **2** (`versionCode` 2) |
| Git tag | `v1.1.0-beta.2` |
| Git commit | the commit tagged `v1.1.0-beta.2` (see `screenshots/14-git-commit-tag.png`) |
| Artifact | `build/app/outputs/bundle/release/app-release.aab` |
| Size | **54,388,890 bytes** (51.9 MB) |
| SHA-256 | `156a660d647a753ccfb6c98e6ce1ccfb628535366beab1db229c2d734ff8c26d` |
| Signer | `CN=Campus Notify Beta, OU=Mobile, O=Campus Notify` (upload key) |
| Key location | `D:\tmp-opencode\week14\upload-keystore.jks`, referenced by the gitignored `android/key.properties` |

Release notes attached to the build: added Crashlytics reporting and the beta
feedback event; no behavioural change to login or announcements; test build, no
production data.

## 2. Checks on the released tree

Run in `14-week-14-deployment-monitoring/`:

| Command | Result | Evidence |
| --- | --- | --- |
| `flutter pub get` | Got dependencies | `screenshots/01` |
| `dart format --output=none --set-exit-if-changed .` | 46 files, **0 changed** | `screenshots/02` |
| `flutter analyze --fatal-infos` | **No issues found** | `screenshots/03` |
| `flutter test --coverage` | **43 tests passed** | `screenshots/04` |
| `flutter build appbundle --release` | `âœ“ Built ... app-release.aab (51.9MB)` | `screenshots/05` |
| AAB hash / signer | see table above | `screenshots/06` |

The 43 tests are the Week 12/13 suite (39) plus 4 new telemetry tests in
`test/telemetry_test.dart`: the event name, the allow-listed parameters, the
non-fatal reporting path, and the crash request path.

## 3. Distribution

**Track:** Play Console â†’ Internal testing.

| Step | Evidence |
| --- | --- |
| AAB uploaded to Firebase App Distribution | `screenshots/17-play-internal-testing.png` |
| Testers added through the allowed email list | same screenshot |
| Release notes / build number `2` visible | same screenshot |
| Installed on the test device | `screenshots/07-adb-install.png` |

The opt-in link was not shared publicly. The keystore and passwords are not in
the repository or in any log. If Play Console access had been unavailable, the
documented fallback was Firebase App Distribution with the same evidence.

## 4. Device test results

Device: Android emulator **Pixel_8**, Android 17 (API 37), `com.example.campus_notify`
1.1.0+2, release APK built with `--dart-define=ENABLE_TELEMETRY_DIAGNOSTICS=true`.

| # | Scenario | Expected | Actual | Evidence |
| --- | --- | --- | --- | --- |
| 1 | Cold start, signed out | login screen | login screen | â€” |
| 2 | Sign in with the mock account | home + announcement list | home, 9+ rows | `screenshots/08` |
| 3 | Beta feedback â†’ confirm | snackbar, event sent | snackbar "Beta feedback sent. Thank you!" | `screenshots/09`, `10` |
| 4 | Analytics dispatch | event accepted by backend | `name=beta_feedback_sent, params screen_name=home`, upload **204** | `screenshots/12` |
| 5 | Synthetic non-fatal | Crashlytics stores a report | `log non-fatal event to persistence` | `screenshots/13` |
| 6 | Forced test crash | process dies, fatal report sent | `Force finishing activity`, `has died`, `Status Code: 200` | `screenshots/13` |
| 7 | Debug token screen | masked token only | `cQYw0CkkSIGg...` | `screenshots/11` |
| 8 | Settings reported | app version available | `app_version: 1.1.0`, version code 2 | `screenshots/12` |

## 5. Findings

1. **Telemetry is wired correctly end to end.** Analytics accepted the batch
   (`uploadAttempted: 204`) and Crashlytics reports were accepted
   (`Status Code: 200`) from build `1.1.0+2`. This is the main thing the lab
   asks to prove.
2. **Crashlytics Gradle plugin must be added via the buildscript classpath.**
   The `plugins {}` marker is not published for
   `com.google.firebase.crashlytics`; the first attempt failed to resolve
   `...gradle.plugin:3.0.6`. Moving to
   `classpath("com.google.firebase:firebase-crashlytics-gradle:3.0.8")` fixed it.
3. **The build machine, not the code, failed once.** Two builds failed with
   `Gradle build daemon disappeared unexpectedly` while the emulator was
   running; the same command succeeded after freeing memory. A CI runner has
   more headroom, but this is worth remembering for weak laptops.
4. **`com.example.campus_notify` is a lab package id.** Play accepts it for
   internal testing but a production app must use a real, owned application id;
   that also means a new Firebase Android app and a regenerated
   `google-services.json`.
5. **No personal data appeared in the examined logs.** The only identity-like
   value is the masked FCM token, and it is truncated by design.

## 6. Impact and decision

| Question | Answer |
| --- | --- |
| Is the pipeline proven? | Yes â€” build, sign, upload, install and telemetry all work. |
| Is the beta ready to expand? | **Not yet.** One emulator and one session. |
| Risk of holding? | Low: no user is blocked; no production traffic exists. |
| Decision | **Continue the limited beta; do not widen** until more testers/sessions confirm stability, then reassess crash-free rate and tester reports. |

The decision rule used: hold the rollout if a key flow crashes for any tester,
if the issue is specific to `1.1.0+2`, or if a report suggests data loss;
otherwise continue. Reason, evidence, owner and fix version would be recorded
here before any stop/rollback.

## 7. Security and privacy review

| Item | Status |
| --- | --- |
| Upload key in repository? | No â€” `key.properties` and `*.jks` are gitignored; keystore outside the tree |
| Secrets printed to logs? | No; only the masked token appears |
| Analytics parameters | allow-list `{screen_name}` enforced by a unit test |
| Crash button shipped to testers? | No â€” compiled only with `ENABLE_TELEMETRY_DIAGNOSTICS` |
| `google-services.json` | committed; contains the public Android API key and project ids, documented as configuration, not a server secret |
| AI input | sanitised: no tokens, emails, user ids or private URLs |

## 8. Next steps

1. Add 5â€“10 testers and let the build run for a few days; re-check crash-free
   users and the `beta_feedback_sent` count per version.
2. Rename the application id before any production track, add the matching
   Firebase Android app, regenerated `google-services.json`.
3. Move signing to CI secrets and add a restricted release job (the Week 13
   workflow deliberately does not sign).
4. Add Crashlytics symbol/obfuscation upload for release builds if R8 is enabled.
5. Add one more event (e.g. `announcement_created`) only after updating the
   allow-list test and `telemetry-events.md`.

## 9. AI usage

See [`ai-log.md`](ai-log.md). Summary: an AI coding agent was used to plan the
folder migration and draft the monitoring code/documentation. The attempt to
use a separate AI log-analysis service failed (no credential configured), so
log interpretation was done manually; every generated change was verified with
`dart format`, `flutter analyze --fatal-infos`, `flutter test` and a real device
run. No tokens, emails or user identifiers were sent to any AI tool.
