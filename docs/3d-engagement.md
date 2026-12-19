# Pantry Merge 1.2.0: 3D pantry shelf and daily play

Plan and log for the 1.2.0 pass. The 1.1.0 redesign log is in `docs/ui-redesign.md`.

Goal: a toy-like 3D board that reads at a glance and feels good to touch, plus a fair reason to come back tomorrow. Rules, balance and energy stay exactly as they are.

## Audit (1.1.0)

| Where | Today | Change in 1.2.0 |
|---|---|---|
| Home (`kit/shell.gd`, `main.gd`, `view/home_art.gd`) | 2D crate with four treats, Play/Continue, Recipe book, Settings. First launch lands here. | First launch opens straight on the board. Home shows Continue, then Today's specials with the streak, then the collection. 3D hero: the crate bumps and a loaf hops out. |
| Board (`view/board_canvas.gd`) | One Control does input, layout, drawing, glides, pops, particles and tips in `_draw()`. | Input and play state stay in `BoardCanvas`. Drawing moves behind `PantryStage`: `PantryStage2D` (the 1.1.0 drawing, unchanged) and `PantryStage3D` (shelf diorama). |
| Items (`view/item_art.gd`) | 27 drawn foods, family badge with step number. | Same foods as chunky clay meshes (`view/food_meshes.gd`), family-shaped tag with the step number on each. |
| Crate | Drawn box, squash on tap, bonk when empty. | Wooden crate with a lid that pops; the new item hops out in an arc. A small glow when energy ticks up. No prompts. |
| Orders (`view/order_card.gd`) | 2D tickets, green when ready, fresh ring. | Stay 2D. A "Served" stamp lands on the ticket and coins clink. |
| Recipe book (`view/recipe_book.gd`) | Grid of drawn items, silhouettes for unknown ones. | A 3D shelf per family on top of the grid (jars and plates), then the looks you can unlock. |
| Feedback (`kit/sfx.gd`) | Synth tones, single haptic pulse lengths. | Named haptic patterns (tick, select, thud, success, error), soft click layered on tones, small random pitch, rising pitch on merge streaks. |
| Settings | Sound, vibration, theme, text size, reduce motion, tips. | Adds Graphics (Auto, High, Balanced, Saver, Simple board) and Shake (Off, Low, Full). Debug builds: perf overlay. |
| Engagement | Endless board, recipe book, level ups. | Today's specials (3 daily goals, one swap), forgiving streak with two freezes, pantry collection of 8 looks, day summary with personal bests, 15 achievements, stats. |

## Architecture

- `view/pantry_stage.gd`: what the board needs from any drawer. Layout, `cell_rect`, `cell_at`, `board_point`, `is_busy`, and events (`on_spawn`, `on_move`, `on_merge`, `on_serve`, `on_bonk`, `on_energy`). Motion timelines live here so both drawers show the same thing.
- `view/pantry_stage_2d.gd`: the 1.1.0 drawing.
- `view/pantry_stage_3d.gd`: `SubViewport` with its own world, orthographic camera at 48 degrees, one warm sun, blob shadows, one `MultiMeshInstance3D` per food type so a full board stays a few draw calls.
- `view/mesh_kit.gd`: rounded boxes, chamfered cylinders, pills, blob shadow quad, all with baked vertex colour and fake ambient occlusion.
- `app/`: pure classes with tests. `EffectsClock`, `QualityWatch`, `DayKey`, `Streak`, `Specials`, `PantryStats`, `Achievements`, `Collection`.

## Budgets

Play screen, full board, High: at most 80 mesh and multimesh nodes, 8 materials, 64 live particles, 60k triangles, 90 draw calls. `tools/perf.gd` prints the counts.

## Engagement rules

- Rewards are looks only. Energy, coins and orders stay as the rules have them.
- Specials vanish at midnight; nothing is lost. One free swap a day.
- The streak keeps up to two freezes, one back every seven days played. Best streak and days played always show.
- Every look has a stated condition. No timers, no random drops, no notifications.

## Log

1. Audit and baseline: 44 tests, 2D board measured at 414 draw calls on the starting board and 1339 on a full board (Simple board, `tools/perf.sh` with `PERF_GRAPHICS=4`).
2. Stage split: the 2D drawing moved behind `PantryStage2D`; a screenshot of the board matches 1.1.0 pixel for pixel.
3. 3D shelf: stepped oak shelf, papered wall, 27 clay foods, crate with a lid. The Compatibility renderer draws a sun with shadows in its own pass, which comes out brighter, so that sun gets 0.26 of the energy.
4. Feel: merges bring the two items together, then the new one pops with a puff per family; hit stop and a little shake from step 4 up; named haptic patterns; a "Served" stamp on the ticket.
5. Engagement: specials, streak, looks, bests, achievements, stats, first-launch straight to the board.
6. Performance: Auto steps down a level when the slowest tenth of frames stays over 20 ms for 3 s; foods do not cast real shadows. `Viewport.scaling_3d_scale` with bilinear scaling is used for render scale on the SubViewport.

| State (High) | Draw calls | Triangles | Mesh nodes | Materials |
|---|---|---|---|---|
| Starting board | 190 | 20.7k | 15 | 4 |
| Full board | 218 | 52.8k | 40 | 4 |
| Full board, merges and a serve in flight | 219 | 55.1k | 40 | 4 |

Counts include the 2D HUD and tickets, which take about 180 draw calls on their own (unchanged from 1.1.0). Measured under xvfb with llvmpipe; frame times there mean nothing, so the phone check in the PR is the real test.
