# Pantry Merge 1.3.0: board looks and feel

Log of the pass that reshaped the 3D board after 1.2.0. Rules, balance, save keys and screens are unchanged. Everything is still built in code: no imported models, textures or plugins. Screenshots: `docs/screens/juice/`.

## Audit of 1.2.0

| Rank | Where | Problem | Now |
|---|---|---|---|
| P0 | `view/pantry_stage_3d.gd` light | The light board burns out to yellow, so pale foods and cells run together | `view/cosy_light.gd`: one balanced sun and fill for each theme |
| P0 | `view/food_meshes.gd` | Berry reads as a tomato; flour, dough, milk and cream vanish into the cell; tart and pie, layer cake and gateau look alike | All 27 foods rebuilt around one clear outline each |
| P0 | Crate | Hides the row behind it | Lower chest that stays inside its cell |
| P0 | `view/order_card.gd` | Tickets clip at text size 1.3 | Height follows the text, two lines are always reserved |
| P0 | `ui/tokens.gd` | Light `warn`, `gold`, `success` and `danger` fail contrast on `surface_alt` | Darker values, checked by tests |
| P0 | `ui/tokens.gd` | Reduce motion plays movement at twice the speed | Movement is skipped and a 0.12 s fade takes its place |
| P1 | Board in dark | Cells and tray are almost the same brown | Lighter cells, darker rails, brighter highlight |
| P1 | Drag | Thin frame, no sense of a match | Rounded frame, glow, and the item leans towards the match |
| P1 | Crate | Looks the same when empty or when the board is full | Gold bolt ready, grey 0 empty, amber ! full |
| P1 | `view/hud.gd` | Energy button is 40 dp and cuts off the countdown | 48 dp with a pressable lip |
| P1 | `kit/shell.gd` | Fixed top gap of 90 px, whatever the phone | Follows the display cutout, keeps clear of the gesture strip |
| P1 | `view/pantry_view.gd` | Tickets are rebuilt on every tap; a long tip moves the board | Tickets are reused; the tip line keeps its height |
| P2 | Stage | Wallpaper stops beside the tray, square viewport corners, 2D particles are not pooled | Table and wall fill the view, rounded corners, one pool |

## Quality levels and reduce motion

| | High | Balanced | Saver | Simple board (2D) | Reduce motion (any level) |
|---|---|---|---|---|---|
| Particles | Full | 50% | Merges, serves and new foods only, 25% | 70% | None |
| New item from the crate | Full arc, squash on landing, flour puff | Arc at 80%, squash at 70%, half puff | Straight glide | Arc at 60%, squash at 60% | Appears with a 0.12 s fade |
| Crate | Lid pops, bounces, squashes | Same, 70% squash | Lid pops, no squash | 60% squash | Still |
| Held item | Lifted with a shadow, leans to a match | Same | Same | Same | Same, without bobbing |
| Cells that take it | Highlight with a soft pulse | Same | Same | Same | Steady highlight |
| Merge | Pop, burst, ring, short hit stop | Pop, half burst, ring | Simple pop, few particles | Pop, ring | 0.12 s fade over the cell |
| Refused crate | Shake and mark | Same | Same | Same | Mark only |
| Real shadows | Tray and crate | None | None | None | As the level |
| Render scale | 100% | 85% | 70% | 100% | As the level |

The numbers live in `Graphics.PARAMS`. Screen shake keeps its own setting.

## Conventions

- `view/clay.gdshader` reads roughness from vertex alpha: 1 is matte, about 0.4 is satin (`MeshKit.clay()`, `MeshKit.satin()`). Colours that end up on see-through things, such as badges and particles, need alpha 1.
- `FoodMeshes.mesh(chain, tier, lod)` builds fewer segments on Balanced and Saver.
- Scatter in particles uses a random generator of its own, never the one of the rules.
- Android does not report the gesture strip while the app is full screen, so `Shell.margins()` keeps 24 dp free at the bottom on phones.
- Buttons of the play screen use the `PlayButton` and `ServeButton` theme variations, which have the lip.

## Measurements

`tools/perf.sh`, before and after. Draw calls include the 2D interface, about 180 of them.

| Level | Board | Draw calls | Triangles | Mesh nodes | Materials |
|---|---|---|---|---|---|
| High | Start | 190 to 194 | 20,724 to 22,338 | 15 to 16 | 4 to 4 |
| High | Full | 218 to 222 | 52,804 to 53,827 | 40 to 41 | 4 to 4 |
| High | Busy | 219 to 223 | 55,108 to 55,363 | 40 to 41 | 4 to 4 |
| Balanced | Full | 215 to 220 | 49,132 to 45,334 | 40 to 41 | 4 to 4 |
| Balanced | Busy | 216 to 221 | 51,436 to 46,798 | 40 to 41 | 4 to 4 |
| Saver | Full | 215 to 220 | 49,132 to 40,069 | 40 to 41 | 4 to 4 |
| Saver | Busy | 216 to 221 | 51,436 to 41,053 | 40 to 41 | 4 to 4 |
| Simple | Start | 414 to 421 | 22,052 to 23,364 | | |
| Simple | Full | 1,339 to 1,395 | 53,088 to 57,534 | | |

Counts only: frame times under a software renderer say nothing about a phone.
