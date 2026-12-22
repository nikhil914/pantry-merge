# Play Store release checklist

Checked against Google's requirements on 22 December 2026.

## What the build declares

- Package `com.redbrickdev.pantrymerge`, version 1.2.0 (code 3). The package name cannot change after the first upload.
- Target SDK 36 (Android 16), which Play requires for new apps since 31 August 2026. Minimum SDK 24 (Android 7).
- One permission: vibration. No internet permission.
- Android backup of app data is off.
- No ads, analytics, crash reporting or other SDKs.

## Build the bundle

Play takes an Android App Bundle, not the APK. The `Play` export preset builds it through Gradle. Keep `version/code` the same in both presets, and raise it for every upload.

- On GitHub: publish release `v1.2.0`, or run the **Release** workflow with that tag and `build: release`. It attaches a signed `.aab` next to the APK. It needs the four `RELEASE_*` secrets in this repository.
- On a PC: `tools/build_aab.sh`, with the `GODOT_ANDROID_KEYSTORE_RELEASE_*` variables set. It writes `build/pantry_merge.aab`.

In Play Console, the first upload sets up Play App Signing. If Google makes the app signing key, a copy of 1.0.0 installed from GitHub cannot update to the Play version and has to be uninstalled first, which clears its progress. To keep them compatible, choose to use your own key there and give it the key that signed 1.0.0.

## Create the app

- [ ] Name Pantry Merge, default language English, Game, Free.
- [ ] Store listing, icon, feature graphic and screenshots from `docs/store/listing.md`.
- [ ] Contact email. The privacy policy points people to it.

## App content answers

| Form | Answer |
|---|---|
| Privacy policy | https://nikhil914.github.io/pantry-merge/privacy/ |
| Ads | No, the app has no ads |
| App access | All functionality is available without special access |
| Data safety: collects or shares user data | No |
| Advertising ID | No, the app does not use it |
| Target age group | 13 and over. The cartoon food can read as aimed at children, and 13+ keeps the app out of the Families policy |
| Appeals to children | The store may ask; the app is not designed for children |
| Government app, financial features, health | No, none, none |
| News app | No |

Content rating questionnaire, category Game: no to violence, fear, sexuality, language, drugs, alcohol and gambling. No user interaction, no location sharing, no digital purchases. Coins are earned in play and cannot be bought.

## Closed test

Personal developer accounts created after 13 November 2023 have to run a closed test before production. Older accounts and organisation accounts can skip this part.

- [ ] Upload the bundle to a closed testing track. Internal testing does not count.
- [ ] Have at least 12 testers opted in for 14 days in a row. Invite a few more, because anyone who leaves early does not count.
- [ ] Ask them to play during the test.
- [ ] Then choose **Apply for production** on the dashboard and answer the questions about the test. Google usually answers within seven days.

## Check on a phone first

- [ ] The new icon in round and square launcher shapes.
- [ ] The board on Graphics Auto: smooth, and nothing hidden behind the camera cutout or the navigation bar.
- [ ] Back gesture from the board, a sheet and the home screen.
- [ ] Close the app, reopen it: the board, coins and energy carry over.
- [ ] Settings, Credits: the licence text scrolls.
