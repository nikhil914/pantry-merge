# Pantry Merge

Merge-2 with orders. A cosy pantry board: tap the crate to make basic ingredients, drag two identical items together to make the next one up the chain, and serve customer orders for coins and XP.

Offline, no ads, no data collection. Android only, portrait. Package `com.redbrickdev.pantrymerge`. Current version: 1.3.0 (clearer 3D foods, softer light and livelier merging).

## Download

Version 1.0.0: [pantry-merge-1.0.0.apk](https://github.com/nikhil914/rolling-towers/releases/download/apps-v1.0.0/pantry-merge-1.0.0.apk), released from the rolling-towers repository before the game moved here. Later versions are on this repository's [releases page](https://github.com/nikhil914/pantry-merge/releases).

## Development

Godot 4.6.3 stable, GDScript with static typing, Compatibility renderer, GUT 9.6.1 for tests. Put `godot` on `PATH` or set `GODOT=/path/to/godot`.

```sh
tools/test.sh               # GUT suite plus a 600-frame headless boot; fails on any error or warning
tools/build_apk.sh          # unsigned release APK in build/
tools/build_aab.sh          # Play Store bundle in build/, signed when the keystore variables are set
tools/store_art.sh          # launcher icons, Play Store graphics and screenshots
tools/shot.sh out.png 1     # screenshot of level 1 under xvfb
tools/perf.sh               # draw calls and triangles of the 3D board in three states, under xvfb
godot --headless --path . -s res://tools/make_data.gd   # regenerate the balance data in data/
```

| Folder | What |
|---|---|
| `rules/` | Game rules as RefCounted and Resource classes, no Nodes, tested headless |
| `app/` | Pure classes around the rules: specials, streak, stats, achievements, looks, graphics levels, effects clock |
| `view/` | Thin Control views that draw rules state and forward input |
| `data/` | Balance `.tres` files, written by `tools/make_data.gd` |
| `tests/unit/` | GUT tests |
| `kit/` | Shell: title, level grid, settings, results, save, sound, UI helpers |
| `icon/` | Launcher icons |
| `tools/` | Data generator and the test, build and screenshot scripts |
| `addons/gut/` | GUT, excluded from exports |

## Release

1. Bump `config/version` in `project.godot` and `version/code` in both presets of `export_presets.cfg`.
2. Add `docs/release-notes/vX.Y.Z.md`.
3. Publish a GitHub release tagged `vX.Y.Z`, or run the **Release** workflow by hand with that tag and `publish` ticked.

The workflow signs with the repository secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD`. They hold this game's own key. Copies of 1.0.0 were signed with an older key and cannot update to later versions. Without the secrets it builds a debug APK instead.

The same workflow attaches the signed `.aab` for Google Play. The steps for Play Console, the listing and the form answers are in [docs/store/](docs/store/README.md), and the [privacy policy](https://nikhil914.github.io/pantry-merge/privacy/) is hosted.

The full handoff report, with the rules as built and the project rules, is in [docs/handoff.md](docs/handoff.md).

## History

Split out of [`apps/pantry_merge`](https://github.com/nikhil914/rolling-towers/tree/main/apps/pantry_merge) in nikhil914/rolling-towers on 2026-12-17, with its commit history.

## Third-party licences

| Path | Source | Licence |
|---|---|---|
| `addons/gut` | [GUT 9.6.1](https://github.com/bitwes/Gut) | MIT, see `addons/gut/LICENSE.md` |
| `kit/Fredoka.ttf` | [Fredoka](https://github.com/google/fonts/tree/main/ofl/fredoka) by The Fredoka Project Authors | SIL Open Font License 1.1, see `kit/Fredoka-OFL.txt` |
