# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-12-05 (Pixel 2, #71)_

## Where we are

- **Spec 04 "Going big" is fully built** (#44-#52, #29-#31, #65): long road and zoom, camp and diamonds,
  saving, menus and tree, builders and eras, finds and statues, big gremlin, factory and golem, heavy things,
  the clock, trucks, digger, catapult. End-of-spec crew 79-107 fps. Details: the notes in
  [docs/notes](notes/README.md).
- **Spec 05 "Pixel look, raccoons and the base" is APPROVED** (PO merged it, 2026-12-04;
  [05-pixel-look.md](specs/05-pixel-look.md), vision revision 5). Issues "Pixel N" in the build order of §14:
  #70 pixel base and speed, #71 mountain and background, #72 raccoon crew, #73 bear and golem,
  #74 vehicles, #75 the base, #76 menus and names, #77 clean-up.
- **#70 Pixel 1 built** ([pixel.md](notes/pixel.md)): `tools/art/` draws the sheets into `src/art/`
  (Endesga 32 only, checked by a test); raccoon sprites follow what they do; zoom in whole-pixel stops
  (4, 3, 2, 1 px, then far). `tools/clip.gd` + `tools/art/gif.js` record PR clips (branch `clips`).
- **#71 Pixel 2 built**: 30 junk pictures (two per kind of thing, so prices and saves stay), 14 find
  pictures, a bigger suitcase, armchair and clock; deeper things darker and the edge lit by the low sun
  (a palette shader), a dim junk pile inside; hits make things jump, heavy things shake, falling things
  tumble by quarter turns, finds twinkle; the dusk sky, heaps, crane, power lines, dirt and road of the
  samples. End-of-spec crew 75-136 fps, faster than `main` at every stop ([speed.md](notes/speed.md)).

## Next step

1. **#72 Pixel 3: the raccoon crew** (every tool, builder lives, bonk, cheer, worship, far-view dots).
   The sample tool is outside the repo: `Desktoppixel-samplesmake-samples.js`; the parts already moved
   are in `tools/art/`.
2. Then #73-#77 in order. Each PR shows a clip from the real game.
3. **PO playtest at the end of spec 05** (its §17 questions). Still open from spec 04 (§18): income on the
   long road, best tree node, builders and worship, big gremlin and golem strength, heavy things, the clock,
   trucks, diggers and catapult as big moments, era 3 length (~63 min), smooth with a huge crew?
4. #26 recorded sounds.

Offered wild ideas, parked for the machine age (PO preferred eras, 2026-11-30): (A) giant mallet gremlin,
(B) bomb gremlins, (C) magnet balloon, (D) conveyor belt home, (E) wrecking ball made of a gremlin, (F) moon
pull, (H) gremlin tower. (G) golden things went into spec 04's finds.

- Unused: `TreasureBook` (plushie lines, could go). Only builders worship: haulers and smashers never idle.
  New things that must survive closing: see [saving.md](notes/saving.md).

## Open points

- Assumed, not explicitly confirmed: side view. (Buttons as money: replaced by diamonds, 2026-11-30.)
- Tool levels: the little mallet is level 0, so the three bought levels are big mallet, pickaxe, drill.
- With many smashers, things pile up faster than haulers carry them: balance for the playtest.
- One hit makes a small slide; the catapult (#29) is what should make big ones.
- The game's name is undecided.
- Pixel art: a window that is not 16:9 still shows black bars, not background (spec 05 §3); mountain things
  lie upright now (no tilt), which #71 may revisit.
- The squash merges up to #57 show the account's main email as author (GitHub used it). New merges keep
  the noreply address by rebase merging ([tooling.md](notes/tooling.md)). The PO decides about the old ones.
- Stutter: an empty Godot window on the PO's PC (144 Hz) has slow frames too (worst 15 ms). Ask when they see it.
- Smart App Control on the PO's PC now blocks the unsigned exe; the PO plays from the project with local
  Godot (`Godot_..._console.exe --path .`) instead. Signing only matters once others play.

## PO direction

- **The upgrades are what matters most.**
- **Direction of 2026-11-30, now in spec 04:**
  - It must feel **massive**: slow at the start, then ramping up nicely.
  - Home (village/factory) is too close to the mountain; more distance, and the player can **zoom in/out**
    (spec 03 left zoom out; vision has it in M3).
  - **Separate menus:** a really cool **skill tree**; a **hiring** menu with new kinds (crazy golems, big
    gremlins); a **vehicles** menu.
    All three are needed; no order preferred.
  - **No more buttons.** Haulers bring the trash to the gremlins' **factory**, which turns it into
    **diamonds**: that is the money.
  - **Better graphics** where needed; the house on the left looks bad.
- After 2-3 hours it should **go insane**: one **BIG massive machine** you build and keep making crazier
  (assembly lines, cranes). Hauling grows: by hand, then cars, then planes (2026-11-29). A future spec,
  not approved yet; #28's carts are the first step on that road.
- It must be what people love; make removing feel cool. Money doesn't matter.
- Explain in plain language. The PO likes being offered several ideas.
- **Start new chats often to save context.**
- **Playtest only milestones** (2026-12-01), not each ticket. This replaces spec 04 §15's "each step ends
  with a short playtest".
