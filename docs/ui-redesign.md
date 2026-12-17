# Pantry Merge: UI redesign log

Plan: [ui-redesign-prompt.md](ui-redesign-prompt.md). Rules, level data and balance are unchanged; the 19 original tests pass untouched.

## Audit status

| # | Problem | Status |
|---|---|---|
| A1 | HUD was three text labels | Done: level chip with XP bar, coin chip, energy chip with countdown |
| A2 | Order cards with a separate Serve button | Done: the whole ticket is the button, green when ready, fresh ring in the corner, "Needs ..." hint when not |
| A3 | Numbered flat shapes | Done: 27 food drawings, family shape badge with the step number |
| A4 | Fixed instruction footer | Done: one tip at a time, each gone once done; Help sheet |
| A5 | Dead Refill button | Done: refill lives in the energy sheet |
| A6 | Clipped energy text on the crate | Done: energy chip, bolt badge on the crate, crate sleeps when empty |
| A7 | No motion | Done: lift, glide, swap slide, spawn arc, merge pop with ring and crumbs, serve fade, crate squash and bonk |
| A8 | Drag only | Done: tap an item, then its target (never swaps); arrows and Enter on the keyboard |
| A9 | Silent failures | Done: out-of-energy sheet, board-full line, bonk |
| A10 | Silent level up | Done: level-up sheet naming the new family |
| A11 | Generic dark theme | Done: warm light and dark palettes, System/Light/Dark setting |
| A12 | 44 dp targets | Done: 48 dp minimum, icon buttons for Back, Help and Close |
| A13 | Nothing for screen readers | Done in code: board name and cell description, order names, live item line. Not yet checked with TalkBack on a phone |
| A14 | Six generic tones | Done: merge pitch climbs a pentatonic scale with the step; spawn, swap, serve, level sounds and haptic lengths |
| A15 | Two settings | Done: Theme, Text size, Reduce motion, Show tips again, Credits |
| A16 | Strings spread out | Done: `ui/strings.gd` |
| A17 | No record of items made | Done: recipe book, seeded from the board for old saves |
| A18 | Text-only title | Done: drawn crate header, Continue with level and coins |
| A19 | No way to re-read rules | Done: Help sheet from the game bar or H |

## Phase log

| Phase | Result |
|---|---|
| P1 Foundation | Tokens, palettes, strings, theme, icon buttons, HUD chips, settings. Contrast test lowered light orange and green until buttons and tickets reach 3:1 and their text 4.5:1 |
| P2 Food board | Item drawings, badges, crate, board frame; `tools/item_sheet.gd` renders `screens/items.png` |
| P3 Input and motion | Board canvas rewrite with tap mode and keyboard cursor; `TapInput` tests cover the never-swap rule |
| P4 Juice and flows | Particles (48 at most), pentatonic merge, haptics, tickets, energy and level-up sheets |
| P5 Onboarding and accessibility | Tips (tested), Help, accessible names, live line, keys 1 to 3 and H |
| P6 Recipe book | Discovery (tested), book screen |

Saved data keeps the 1.0.0 `pantry` format. New keys: `theme`, `text_scale`, `reduce_motion`, `tips`, `discovered`.

## Screens

Before: `screens/before-home.png`, `screens/before-game.png`.
After: `screens/after-*.png` (light and dark), `screens/items.png`.

## Still open

1. TalkBack check on a phone (Godot 4.6 AccessKit support on Android).
2. Haptic lengths tuned on two phones.
3. Store screenshots once the art is approved.
