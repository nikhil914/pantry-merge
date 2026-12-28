# Google Play release: steps in order

Requirements checked on 22 December 2026. Package `com.redbrickdev.pantrymerge`, version 1.3.0, version code 4.

| File | What |
|---|---|
| [listing.md](listing.md) | Store listing texts, category, tags, contact details |
| [app-content.md](app-content.md) | Answers for every App content form, with the basis in the code |
| [release-notes.txt](release-notes.txt) | "What's new" text for the first Play release |
| [graphics/](graphics/) | Icon, feature graphic and phone screenshots |

## 1. Get the signed bundle

Play takes an `.aab`. The Release workflow builds, signs and checks it (`tools/check_bundle.sh`); a trial build of 1.2.0 passed on 23 December 2026.

- [ ] Check that this repository has the Actions secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD` for this game's own key. Without them the workflow only makes a debug APK.
- [ ] Publish release `v1.3.0`, or run the **Release** workflow with tag `v1.3.0`, `build: release` and `publish` ticked. It attaches `pantry-merge-1.3.0.aab` and the APK to the release. Without `publish`, the files stay with the workflow run for 7 days and no release is made. To build on a PC instead, run `tools/build_aab.sh` with the `GODOT_ANDROID_KEYSTORE_RELEASE_*` variables set.

Every later upload needs a higher `version/code`, the same in both presets of `export_presets.cfg`, and a new `config/version` in `project.godot`. The workflow stops when the tag and `config/version` differ. New releases go to internal testing by themselves once [play-upload.md](play-upload.md) is set up.

## 2. Check it on a phone

- [ ] The new icon, also with themed icons turned on (Android 13 and later).
- [ ] The board on Graphics Auto is smooth, and nothing sits behind the camera cutout or navigation bar.
- [ ] Back works from the board, a sheet and the home screen.
- [ ] Close and reopen the app: board, coins and energy carry over.
- [ ] Settings: Credits scrolls, and Privacy policy opens the page in the browser.

## 3. Create the app in Play Console

- [ ] **Create app**: name Pantry Merge, package `com.redbrickdev.pantrymerge`, default language English, Game, Free, and your contact email. The package name can never change. A free app cannot become paid later.

## 4. Fill in the forms and the listing

- [ ] **App content**: work through [app-content.md](app-content.md).
- [ ] **Store settings**: category, tags and contact details from [listing.md](listing.md).
- [ ] **Main store listing**: texts from [listing.md](listing.md), images from [graphics/](graphics/).

## 5. Choose the signing key before anyone installs from Play

- [ ] Google makes its own app signing key by default, and this game's key becomes the upload key. That is fine for new players.
- Copies of 1.0.0 from GitHub are signed with an older shared key, so no build from 1.2.0 on can update them. They have to be uninstalled first, which deletes their progress. The only way around it is to give Google that older key with **Change key** on the Play app signing page, before the first open testing or production release and best before the closed test. ([Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756?hl=en))

## 6. Closed test

Only for personal developer accounts created after 13 November 2023. Other accounts can go to step 7. ([Testing requirements](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en))

- [ ] Upload the bundle to a closed testing track, with [release-notes.txt](release-notes.txt). Internal testing does not count.
- [ ] Get at least 12 testers opted in for 14 days in a row. Invite a few more, because anyone who leaves early does not count.
- [ ] Ask them to play during the test, and keep their feedback for the questions that follow.
- [ ] On the dashboard, choose **Apply for production** and answer the questions. Google usually replies within seven days.

## 7. Production

- [ ] Pick the countries, create the production release with the bundle and [release-notes.txt](release-notes.txt), and send it for review.
- [ ] On the Play Console home page, check that the package shows as registered for Android developer verification. ([Android developer verification](https://android-developers.googleblog.com/2026/06/android-developer-verification.html?m=1))

## Play rules and how this app meets them

| Rule | This app | Source |
|---|---|---|
| New apps target Android 16 (API 36) | `target_sdk` 36 in the `Play` preset, minimum 24 | [Target API level](https://support.google.com/googleplay/android-developer/answer/11926878?hl=en) |
| 64-bit code supports 16 KB pages | The arm64 libraries of the Godot 4.6.3 template are aligned to 16 KB | [16 KB pages](https://android-developers.googleblog.com/2025/05/prepare-play-apps-for-devices-with-16kb-page-size.html?hl=en) |
| Icon 512x512 PNG; feature graphic 1024x500 without alpha; 2 to 8 phone screenshots | `graphics/`; six screenshots at 1080x1920 without alpha | [Preview assets](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en) |
| Privacy policy linked in Play Console and inside the app | Hosted page, and a link in Settings | [User data policy](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en-GB) |
| Name 30, short description 80, full description 4000 characters | See `listing.md` | [Create your app](https://support.google.com/googleplay/android-developer/answer/9859152) |
