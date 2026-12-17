# Pantry Merge: UI redesign prompt

Implementation spec for the Pantry Merge UI redesign. Same method as the Game Last Footstep redesign prompt (`docs/ui-redesign-prompt.md` in nikhil914/Game-Last-Footstep): audit first, then a design system, then phases with acceptance checks, accessibility, feel, screenshots and tests. The stack-specific parts are rewritten for Godot.

Repo state when written: Pantry Merge 1.0.0 (version code 1), commit cb9a087.

## 0. Hard constraints

- Stack fixed: Godot 4.6.3 stable, GDScript with static types everywhere, Compatibility renderer, portrait 1080x1920 canvas, `canvas_items` stretch, `expand` aspect. Android only.
- Do not change game rules, balance or save data shape. `rules/`, `data/balance.tres` and `tools/make_data.gd` stay as they are. `tests/unit/test_merge_board.gd` and `tests/unit/test_merge_game.gd` stay green and unchanged. Add tests; never weaken existing ones.
- Energy, coins, refill price and the fresh-order bonus are rules of this game, so they stay. The redesign only changes how they are shown and explained. No ads, no purchases, no new timers, no new currencies.
- The game state save key `pantry` keeps its format. New UI state (settings, tips seen, discovered items) goes in new keys, so a 1.0.0 save loads unchanged.
- Work only inside `apps/pantry_merge/`. Do not edit `apps/_kit/`, `apps/tools/`, `addons/` or the shared release workflow. Change the app's own `kit/` copy instead.
- `apps/tools/test.sh pantry_merge` passes before every commit, with no ERROR or WARNING in the boot output.
- Art is drawn in code (`_draw()` shapes), never emoji glyphs and never imported images. No plugins.
- Every new player-facing string goes in `ui/strings.gd`.
- Never use names, art or audio of existing games.
- Git author `Nik <nikhilranjan914@gmail.com>`, Conventional Commits, no tool or assistant attribution anywhere.

## 1. Current state audit

Files: `main.gd` (Shell hooks), `view/pantry_view.gd` (HUD, order cards, board, footer), `view/board_canvas.gd` (grid drawing and drag input), `view/item_art.gd` (flat shapes with a tier number), `view/item_icon.gd`, `kit/shell.gd` (title, settings, results, back), `kit/ui.gd` (theme), `kit/sfx.gd` (synthesised tones).

| # | Where | Problem | Fix |
|---|---|---|---|
| A1 | pantry_view HUD | Three plain text labels ("Level 1 0/10 xp", "0 coins", "Energy 30/30"); XP progress is only a fraction | HUD chips with drawn icons and an XP bar (§7.1) |
| A2 | Order cards | Each card carries a 132 px "Serve" text button; the three cards take about 300 px; ready and not-ready cards look almost the same; the fresh bonus is a "+50%" text with no sense of time left | Whole card is the button; ready state is unmistakable; fresh ring shows time left (§7.2) |
| A3 | item_art | Items are numbered flat shapes. Flour and Dough differ only by a digit; the pantry theme is not visible; names only show after a tap | Drawn food icon per item, chain shape kept as a badge with the tier number (§5) |
| A4 | Footer | Instruction line "Tap the crate. Drag two matching items together." always visible | Teach by doing (§9); rules in a Help sheet |
| A5 | Footer | Refill button always on screen, disabled almost all the time (dead button) | Refill lives on the energy chip and in the out-of-energy sheet |
| A6 | Crate | Energy count drawn as 26 px text clipped at the crate corner | Energy chip in the HUD; crate shows a small bolt badge |
| A7 | Drag | Item teleports on drop; no spawn, merge or swap motion; the only target hint is the hovered tile turning green | Lift, glide, merge pop, spawn arc, swap slide; matching items glow while dragging (§6, §8) |
| A8 | Input | Tap only selects; no way to play without dragging; no keyboard play on the board | Tap item, then tap target; keyboard cursor (§6) |
| A9 | Feedback | Crate at 0 energy or on a full board only plays a low tone; the reason is never shown | Out-of-energy sheet; board-full toast; crate bonk (§7.3) |
| A10 | Level up | Levels and new chains unlock silently; only the HUD number changes | Level-up sheet naming the new ingredient family (§7.4) |
| A11 | Theme | Generic dark navy kit theme shared with the other apps; no light mode | Warm pantry tokens, light and dark (§4) |
| A12 | Touch targets | Buttons 132 px (about 44 dp on a 360 dp phone); Back is a wide text button | 48 dp minimum (144 px); icon buttons |
| A13 | Accessibility | Board is one custom drawing with no name; screen readers get nothing; no announcements | Board name and cursor description, live announcements, keyboard path (§13) |
| A14 | Sound | Six generic tones; a tier-5 merge sounds like a tier-1 merge | Merge pitch climbs a pentatonic scale with tier; spawn, swap, serve, level-up sounds (§11) |
| A15 | Settings | Only Sound and Vibration | Theme, Text size, Reduce motion, Show tips again, Credits (§12) |
| A16 | Strings | Player text spread through four scripts | `ui/strings.gd` |
| A17 | Meta | Nothing records which items a player has made; the chain ladder is never shown | Recipe book with discovered items (§14) |
| A18 | Title | Text only; "Open the pantry" whether new or returning | Drawn pantry header; Continue with level and coins when a save exists |
| A19 | Help | No way to re-read the rules | Help sheet with three illustrated rule cards (§9.2) |

## 2. Design pillars

1. Theme maps to rule: a cosy kitchen counter. The board is a chopping-board grid, the crate is a pantry crate, each chain is an ingredient family that climbs from raw to finished dish, and orders are paper tickets clipped above the counter.
2. Every input answers within one frame (visual) and with a sound and buzz at once. Many small responses to one action.
3. Calm board first. Motion only on actions (spawn, merge, serve, level up). No constant flashing; the only idle motions are a soft crate breathe when energy is full and a slow glow on ready orders, both off with reduce motion.
4. Teach by doing; one short line at a time.
5. Progress always visible and always saved (already true for game state; now also for UI state).

## 3. Characters

None. The crate and the ingredients carry the feel: the crate squashes when tapped and bonks when empty; items lift, lean and pop.

## 4. Visual design system

### 4.1 Tokens (`ui/tokens.gd`)

- Units: the canvas is 1080 px wide and phones are 360 to 412 dp wide, so 1 dp is 2.6 to 3 px. Use 3 px per dp; a 48 dp target is 144 px.
- Spacing 4, 8, 12, 16, 24 dp. Radii 8 (chips), 16 (cards), 24 (sheets). One shadow (offset 2 dp, soft).
- Type (Fredoka, bundled, OFL): Display 34 sp, Title 22, Body 16, Label 14, Caption 12. A Text size setting scales by 1, 1.15 or 1.3 (Godot cannot read Android's font scale).
- Motion: fast 120 ms, base 220 ms, slow 400 ms. Ease out for enter, ease in for exit, back-out for pops. Reduce motion halves durations and drops particles, squash and idle motion.

### 4.2 Colour

- Roles, light and dark: bg, surface, surface_alt, board, cell, cell_alt, outline, ink (text), muted, primary (warm orange), on_primary, success, warn, danger, gold, scrim.
- Light: paper cream background, wooden board, cream cells, dark brown ink. Dark: cocoa background, dark wood board, lighter cells so the food still reads.
- Body text at least 4.5:1 on its background; status colours at least 3:1. Checked by a test.
- Theme setting: System (follows `DisplayServer.is_dark_mode()`), Light, Dark.

### 4.3 Board rendering

- Board: rounded wooden plate with a soft inner shadow; cells are cream squares with a faint checker.
- Items sit centred at 0.8 of a cell with an ink outline so shapes read at 40 dp.
- Tier badge: small token at the bottom right in the chain's badge shape (circle, square, triangle, diamond, hexagon) with the tier number, so chain and tier never rely on colour alone.
- Crate: wooden crate with slats and a bolt badge; dimmed with a "zzz" when energy is 0.
- Selected cell: lifted item with a ring. While an item is held, every item it can merge with glows.

## 5. Items (27, drawn in code)

| Chain (badge) | Tiers |
|---|---|
| Grain (square) | Wheat, Flour, Dough, Bun, Loaf, Layer cake |
| Berry (circle) | Berry, Berry bowl, Jam jar, Berry tart, Berry pie, Berry gateau |
| Dairy (hexagon) | Milk drop, Milk bottle, Cream, Butter, Cheese wheel |
| Leaf (triangle) | Sprout, Herb, Salad, Herb soup, Garden platter |
| Bean (diamond) | Bean, Roasted bean, Ground coffee, Coffee cup, Coffee pot |

- Each item identifiable by silhouette at 40 dp: flat fill, one shade, one highlight, ink outline. A silhouette sheet (`tools/item_sheet.gd`) renders all 27 for review.
- Art is keyed by chain title and tier index in `view/item_art.gd`; a test checks every item in `balance.tres` has a drawing, so a future chain cannot ship as a blank.
- A family keeps its colour as it climbs; higher tiers grow slightly and gain a plate or dish under them.

## 6. Input

- Drag (primary): press an item, move 18 px to lift it. The item follows the finger lifted 0.4 cell above it, scaled 1.15, with a shadow. Release on a cell runs `MergeBoard.move` (merge, move or swap, as before). Release off the board glides the item home.
- Tap: tap an item to pick it (ring and lift). Tap an empty cell to move it there, a matching item to merge, the same item to put it down, another item to pick that one instead. Tap mode never swaps, so a stray tap never shuffles the board. Tap the crate for an ingredient.
- Keyboard and D-pad: the board takes focus; arrows move a cursor, Enter or Space picks, places or taps the crate, Escape drops the held item (then goes back), 1 to 3 serve orders, H opens Help.
- Rules state changes at once; animation is a presentation layer that never blocks input.

## 7. Feedback states and flows

### 7.1 HUD (portrait, top to bottom)

1. Top bar 48 dp: back icon, "Pantry" title, help icon.
2. Chips: level badge with an XP bar ("Level 3", bar fills with XP), coins chip with a coin icon, energy chip with a bolt icon, count and a countdown when not full. The energy chip opens the refill sheet.
3. Order tickets (§7.2).
4. Board, filling the remaining height.
5. Item strip: selected item with its name, family and step ("Dough, Grain 3 of 6") and the next item it makes; otherwise the current tip; otherwise empty.

### 7.2 Orders

- Each order is a ticket card and the card is the button (min 48 dp). Items drawn on the ticket with a check badge when that item is on the board. Reward: coin icon and amount.
- Ready: card turns success green with "Serve" and a gentle glow. Not ready: tapping it explains what is missing ("Needs Bun: merge two Dough").
- Fresh bonus: a ring on the ticket's bonus badge empties over the fresh window; the badge reads "+50%" and disappears when the window closes.
- Serve: the items used fade and sparkle on the board, a floating "+N" rises from the ticket, coins count up.

### 7.3 Problem states

- Crate at 0 energy: crate bonk, then a sheet: "Out of energy. Next one in m:ss." with Refill (price) when affordable, and Keep playing.
- Board full: crate bonk and a toast "Board full. Merge or serve to make room."
- Drop off the board: item glides home, soft tone, no penalty.

### 7.4 Level up

Sheet after the serve that levels up: "Level 4", XP bar refills, and the new family if one unlocks ("New ingredients: Leaf" with its first three items drawn). One button: Keep cooking.

## 8. Motion (all within the tokens)

| Event | Spec |
|---|---|
| Lift | item scales to 1.15 over fast, shadow grows |
| Drop move | glide from release point to cell, base, ease out |
| Swap | other item slides to the origin cell, base |
| Merge | both items glide in, result pops 1.0 to 1.3 to 1.0 (back-out, slow), ring burst, 10 particles in the chain colour |
| Spawn | item arcs from the crate to its cell, base; crate squashes 0.9 and springs back |
| Bonk | crate shakes 3 cycles over 180 ms |
| Serve | used items shrink to 0 with sparkles, slow |
| Idle | crate breathes 2.4 s when energy is full; ready tickets glow |

Reduce motion: glides become instant snaps, no particles, no squash, no idle motion.

## 9. Onboarding, help, hints

### 9.1 Teach by doing

Saved per step in `tips`:
1. No crate tap yet: a bouncing pointer over the crate and "Tap the crate for an ingredient."
2. No merge yet and two matching items exist: a ghost hand drags one onto the other and "Drag two matching items together."
3. No serve yet and an order is ready: the ticket glows and "Tap a ready order to serve it."
Each tip hides the moment its action happens. All three can be replayed from Settings.

### 9.2 Help sheet

Three illustrated rule cards (Tap the crate, Merge matching items, Serve orders, fresh orders pay +50%), how energy refills, keyboard controls, accessibility features.

## 10. Persistence

- `pantry` (game state) unchanged.
- New keys in `Save`: `theme`, `text_scale`, `reduce_motion`, `tips` (array of done tip ids), `discovered` (array of "chain:tier").
- Discovered items are also seeded from the current board on load, so 1.0.0 players see what they already made.

## 11. Sound and haptics

- Synthesised tones in `kit/sfx.gd` (no files): tap, spawn, merge (pitch steps up a major pentatonic scale by tier), swap, bonk, serve, level, sheet.
- Haptics: spawn 10 ms, merge 25 ms, serve 40 ms, level 80 ms, bonk 15 ms. Vibration setting respected.
- Sound is never the only carrier of information.

## 12. Settings

Sound, Vibration, Theme (System, Light, Dark), Text size (Default, Large, Largest), Reduce motion (follows the system flag until changed), Show tips again, Credits and licences, version.

## 13. Accessibility

- Touch: every control at least 144 px. Board cells about 47 dp on a 360 dp phone; tap mode and the lifted drag make small cells forgiving.
- Colour: never colour alone. Chain shape badge plus tier number on every item; ready tickets show a check and the word Serve.
- Motion: reduce motion as in §8. No flashing over 3 per second.
- Screen readers: every button has an accessible name; the board's name describes the cursor cell ("Dough, Grain 3 of 6, row 4 column 2"); the item strip is a live region announcing results ("Merged into Bun", "Served for 12 coins", "Level 4").
- Keyboard and D-pad play end to end (§6).
- Text: Text size setting; labels wrap.

## 14. Engagement (no dark patterns)

- Recipe book: every family's ladder, discovered items drawn, undiscovered as ink silhouettes, locked families show the level that opens them. Opened from Home.
- Do not add: daily rewards, streaks, notifications, new timers or currencies. Those would change rules or pressure players.

## 15. Copy

Short and warm. Strings in `ui/strings.gd`. Examples: "Tap the crate for an ingredient." · "Merged into Bun." · "Served for 12 coins." · "Board full. Merge or serve to make room." · "Out of energy." · "Needs Bun: merge two Dough."

## 16. File plan

```
apps/pantry_merge/
  ui/tokens.gd        palettes, sizes, motion, contrast helper
  ui/strings.gd       player-facing text
  ui/ui_icons.gd      drawn icons (back, help, settings, coin, bolt, book, check, pointer, hand)
  ui/icon_button.gd   48 dp icon button with accessible name
  ui/tips.gd          onboarding state machine (no Nodes)
  ui/discovery.gd     recipe book state (no Nodes)
  ui/describe.gd      item and cell descriptions for the strip and screen readers
  view/board_canvas.gd  board drawing, input, presentation layer, particles
  view/item_art.gd    27 food drawings and badges
  view/order_card.gd  ticket card
  view/hud.gd         chips
  view/recipe_book.gd recipe book screen
  view/pantry_view.gd layout, sheets, tips
  kit/ui.gd, kit/shell.gd, kit/sfx.gd, kit/save.gd   app copy, token driven
  tools/item_sheet.gd silhouette sheet
  docs/ui-redesign.md audit status and phase log
  docs/screens/       screenshots
```

## 17. Phases (one PR; one commit or more per phase)

| Phase | Scope | Acceptance |
|---|---|---|
| P1 Foundation | Tokens, light and dark palettes, strings, theme, icon buttons, 48 dp targets, HUD chips, settings skeleton | Contrast test; 1.0.0 save loads; no text buttons below 144 px |
| P2 Food board | 27 item drawings, badges, crate, board styling, silhouette sheet | Art coverage test; sheet screenshot reviewed |
| P3 Input and motion | Lift, glide, swap, merge pop, spawn arc, tap mode, keyboard cursor | Tap mode never swaps (test on the view helper); manual phone checklist |
| P4 Juice and flows | Particles, pentatonic merge, haptics, order tickets with fresh ring, problem sheets, level-up sheet | Reduce motion verified; sheets close with Android back |
| P5 Onboarding and accessibility | Tips, Help, names, live announcements, keyboard, text size | Tips test; board playable with keyboard only |
| P6 Recipe book | Discovery tracking and the book screen | Discovery test; old save seeds the book |

Per PR: screenshots in `docs/screens/`, version bump (`config/version` and `version/code`), audit table status in `docs/ui-redesign.md`.

## 18. Open research

1. Android screen reader support in Godot 4.6 (AccessKit): confirm TalkBack reads Control names on a device.
2. Haptic strength differs a lot by phone; tune the millisecond table on two devices.
3. Item legibility at 40 dp: five-second recognition test with a few people.
4. Store screenshots: home, board mid-merge, level-up sheet, recipe book.
