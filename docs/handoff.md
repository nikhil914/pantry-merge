# Pantry Merge: handoff

Everything needed to pick up Pantry Merge as its own project, without reading the rest of the repository first.

## At a glance

| | |
|---|---|
| Game | Pantry Merge |
| Type | Standalone Android app, portrait |
| Package | `com.redbrickdev.pantrymerge` |
| Version | 1.3.0 (version code 4). 1.2.0 (code 3) added the 3D shelf and daily play, 1.1.0 was the UI redesign |
| Engine | Godot 4.6.3 stable, GDScript, Compatibility renderer |
| Tests | GUT 9.6.1, kept in `addons/gut` |
| Code | [nikhil914/pantry-merge](https://github.com/nikhil914/pantry-merge), split out of [`apps/pantry_merge/`](https://github.com/nikhil914/rolling-towers/tree/main/apps/pantry_merge) in [nikhil914/rolling-towers](https://github.com/nikhil914/rolling-towers) with its history |
| Latest release | [apps-v1.0.0](https://github.com/nikhil914/rolling-towers/releases/tag/apps-v1.0.0), APK: [pantry-merge-1.0.0.apk](https://github.com/nikhil914/rolling-towers/releases/download/apps-v1.0.0/pantry-merge-1.0.0.apk) |
| All releases | New releases: https://github.com/nikhil914/pantry-merge/releases. Version 1.0.0 stays on https://github.com/nikhil914/rolling-towers/releases |
| Status | Released 2026-12-12 as a signed sideload APK. Not on Play yet. |

## What the game is

Merge-2 with orders. A cosy pantry board: tap the crate to make basic ingredients, drag two identical items together to make the next one up the chain, and serve customer orders for coins and XP.

### Rules as built

- Board 7 x 8 cells; cells hold an item (chain, tier) or the crate.
- Five chains with six tiers each, for example Grain: Wheat, Flour, Dough, Bun, Loaf, Layer cake. Also Berry, Dairy, Leaf and Bean.
- Crate tap costs 1 energy and spawns a tier-1 item (weighted, seeded) in the nearest empty cell; no empty cell means no spawn and no cost.
- Drag onto an identical item below max tier merges; onto an empty cell moves; onto anything else swaps.
- Energy: max 30, +1 every 90 s of real time, also while the app is closed (from saved timestamps). Coins buy a refill.
- Three order slots; orders ask for one or two items with tiers from player level. Serving pays coins and XP; levels unlock chains and raise tiers.
- Twist: an order served within 3 minutes of appearing pays +50% (timer ring on the order).
- Whole state saved after every action.

### Content

Endless board and order loop. Numbers (energy, prices, XP curve, chains) in `data/balance.tres`.

Full design brief: [docs/new-games/build-prompt.md](https://github.com/nikhil914/rolling-towers/blob/main/docs/new-games/build-prompt.md) (section "Game 3"). Market reasoning: [docs/new-games/trend-research.md](https://github.com/nikhil914/rolling-towers/blob/main/docs/new-games/trend-research.md).

## Where everything is

All paths are relative to the repository root.

| Path | What |
|---|---|
| `project.godot` | Project settings: 1080x1920 portrait, `canvas_items` stretch, `expand` aspect, autoloads `Save` and `Sfx` |
| `export_presets.cfg` | Two Android presets with the same package `com.redbrickdev.pantrymerge` and version code: `Android` (APK, no Gradle) and `Play` (AAB through Gradle, target SDK 36). arm64-v8a and armeabi-v7a, app data backup off. Exports exclude `tests/*`, `tools/*`, `addons/*` |
| `main.tscn`, `main.gd` | Entry scene. `main.gd` extends `Shell` (`kit/shell.gd`) and plugs in the title, levels and game view |
| `rules/` | Game rules, no Node dependencies: `merge_balance.gd` (MergeBalance), `merge_board.gd` (MergeBoard), `merge_chain.gd` (MergeChain), `merge_game.gd` (MergeGame) |
| `view/` | Thin views that draw rules state and forward input: `pantry_view.gd`, `board_canvas.gd` (input and play state), `pantry_stage.gd` with `pantry_stage_3d.gd` (the 3D shelf) and `pantry_stage_2d.gd` (the flat board), `mesh_kit.gd` and `food_meshes.gd` (clay shapes built in code), `mini_stage.gd`, `home_hero_3d.gd`, `shelf_showcase.gd`, `item_art.gd`, `item_icon.gd` |
| `app/` | Pure classes around the rules, each with tests: `day_key.gd`, `specials.gd` (Today's specials), `streak.gd`, `pantry_stats.gd`, `achievements.gd`, `collection.gd` (looks and the 3D palette), `pantry_meta.gd` (ties them together), `graphics.gd`, `quality_watch.gd`, `effects_clock.gd` |
| `data/` | Balance: `balance.tres` (MergeBalance with chains, written by `tools/make_data.gd`) |
| `tools/` | `make_data.gd` regenerates the balance data. Run with `godot --headless --path . -s res://tools/make_data.gd`. The tuning tables live at the top of that script. `test.sh`, `build_apk.sh` and `shot.sh` (+ `shot.gd`) run the tests, export the APK and take screenshots |
| `tests/unit/` | GUT tests, 83 in all: rules, UI helpers, `test_engagement.gd`, `test_feel_and_quality.gd`, `test_stage_3d.gd` |
| `kit/` | Shell shared with the other small games, first copied from [`apps/_kit/`](https://github.com/nikhil914/rolling-towers/tree/main/apps/_kit) in rolling-towers and now kept here: `save.gd` (JSON save in `user://save.json`), `sfx.gd` (synthesised tones and haptics), `shell.gd` (title, level grid, settings, results, Android back), `ui.gd`, `star_row.gd`, Fredoka font and its OFL licence |
| `icon/` | `icon_192.png`, adaptive `foreground.png`, `background.png` and `monochrome.png` (432x432) |

Also in this repository:

| Path | What |
|---|---|
| `addons/gut/` | GUT 9.6.1 test framework (MIT, see `addons/gut/LICENSE.md`). Exports skip it |
| `.github/workflows/release.yml` | Builds, signs and publishes the APK and the Play bundle for a `v*` release tag |
| `docs/store/` | Play Store steps, listing, form answers, graphics and screenshots |
| `docs/release-notes/` | Notes for each release tag, used as the release body |

## Build, test, release

From the repository root, with `godot` 4.6.3 on `PATH` (or `GODOT=/path/to/godot`):

```sh
tools/test.sh                # GUT suite + 600-frame headless boot, fails on any ERROR or WARNING
tools/build_apk.sh           # unsigned release APK at build/pantry_merge-unsigned.apk
tools/build_apk.sh debug     # debug export (needs GODOT_ANDROID_KEYSTORE_DEBUG_* set)
tools/build_aab.sh           # Play Store bundle at build/pantry_merge.aab (needs a full Android SDK and JDK 17+)
tools/store_art.sh           # launcher icons, store graphics and screenshots
tools/shot.sh out.png 1      # screenshot of level 1 under xvfb; the steps for sample boards, drags, themes and looks are listed in tools/shot.gd
```

`build_apk.sh` needs the Godot 4.6.3 Android export templates and `ANDROID_HOME` pointing at an SDK with build-tools (only `zipalign` and `apksigner` are used, for signing afterwards).

Release (signed APK on GitHub):

1. Bump `config/version` in `project.godot` and `version/code` in both presets of `export_presets.cfg`.
2. Add notes at `docs/release-notes/vX.Y.Z.md`.
3. Publish a GitHub release with tag `vX.Y.Z`, or run the **Release** workflow by hand with that tag and `publish` ticked ([Actions](https://github.com/nikhil914/pantry-merge/actions/workflows/release.yml)). `build: release` signs with the repository secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS`, `RELEASE_KEY_PASSWORD`; `build: debug` makes `com.redbrickdev.pantrymerge.debug` that installs next to the release app.
4. Without the four secrets in this repository, a `release` build falls back to a debug APK.

Keep the package name and the signing key. Android only installs an update over an app signed with the same key, and Play never allows a package name change.

## Project rules carried over

- Rules in `RefCounted` or `Resource` classes, no Nodes, testable headless. Views stay thin.
- All tuning numbers in `.tres`; regenerate with the `tools/` script rather than hand-editing.
- Seeded `RandomNumberGenerator` and fixed steps, so a level or run replays from its seed.
- Touch first: hit targets at least 48 dp (about 120 px at 1080 wide); mouse emulation on for desktop.
- Foods are painted pictures in `art/items/`; other art stays drawn or built in code unless asked for. UI from Containers.
- Offline. No ads, analytics, network or plugins without asking the owner.
- Never use names, art, levels or audio of existing games.
- Git author `Nik <nikhilranjan914@gmail.com>`, Conventional Commit messages, no tool or assistant attribution anywhere.
- Never create, read or commit keystores or passwords.

## 1.2.0: 3D shelf and daily play

Plan and log: `docs/3d-engagement.md`. Screenshots: `docs/screens/3d/`.

- The board draws through `PantryStage`. Graphics Auto, High, Balanced or Saver use `PantryStage3D`; Simple board uses `PantryStage2D`, the 1.1.0 drawing. Rules, balance and energy are unchanged.
- 3D on the Compatibility renderer: one sun (real shadows on High only, foods get blob shadows), orthographic camera at 48 degrees, one `MultiMeshInstance3D` per food, the viewport stops rendering while nothing moves. Full board on High: about 53k triangles, 40 mesh nodes, 4 materials (`tools/perf.sh`).
- A sun with shadows comes out brighter in the Compatibility renderer, so it gets `SHADOW_ENERGY` of the plain sun's energy (`view/cosy_light.gd`).
- Engagement: Today's specials (3 goals from the date seed, one swap a day), a streak with two freezes, 8 looks unlocked by play, day summary with bests, 15 achievements, local stats. Rewards are looks only.
- First launch opens straight on the board; specials, looks and stats show after the first served order.

New settings: `graphics` (0 Auto, 1 High, 2 Balanced, 3 Saver, 4 Simple board), `shake` (0 Off, 1 Low, 2 Full). New save keys, all with defaults so a 1.1 save loads: `stats`, `streak`, `specials`, `achievements`, `looks`, `auto_level`, `simple_offered`, `perf_overlay` (debug builds only; tap the version in Settings five times).

## 1.3.0: board looks and feel

Audit, quality levels, conventions and measurements: `docs/3d-juice.md`. Before and after: `docs/screens/juice/`.

## Painted foods

- `art/items/` holds 27 foods and the crate as 256x256 PNGs, named by `ItemArt.art_id`. `art/sheets/` keeps the raw 2x2 sheets; Godot skips that folder.
- `tools/cut_sheet.py` cuts a sheet with a flat magenta or blue background into sprites. New `.import` files need `mipmaps/generate=true` and `detect_3d/compress_to=0`.
- `view/food_sprites.gd` serves the flat icons and the standing cut-outs on the 3D board. A food without a picture falls back to its drawn icon and clay model.
- The 3D crate stays a model, because its looks recolour it and its lid opens. The crate picture is for Simple board and its home screen.

## Open ideas

- More chains and a second board or room.
- Play Store submission: listing, graphics and form answers are ready in `docs/store/`; follow `docs/store/README.md`.

## Starter brief for a new project

Paste this as the first message or the project instructions of a new project for this game:

> You are working on **Pantry Merge**, a small offline Android game in Godot 4.6.3 (GDScript, static typing, Compatibility renderer, portrait 1080x1920), package `com.redbrickdev.pantrymerge`, current version 1.3.0. The code is at https://github.com/nikhil914/pantry-merge. Read `docs/handoff.md` first. Rules live in `rules/` with no Node dependencies, views in `view/`, balance in `data/*.tres`, GUT tests in `tests/unit/`. Run `tools/test.sh` before every commit; it must pass with no errors or warnings. Follow the project rules in that file.
