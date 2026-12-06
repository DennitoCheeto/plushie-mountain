# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-12-06 (Pixel 8, #77)_

## Where we are

- **Spec 04 "Going big" is fully built** (#44-#52, #29-#31, #65): long road and zoom, camp and diamonds,
  saving, menus and tree, builders and eras, finds and statues, big gremlin, factory and golem, heavy things,
  the clock, trucks, digger, catapult. End-of-spec crew 79-107 fps. Details: the notes in
  [docs/notes](notes/README.md).
- **Spec 05 "Pixel look, raccoons and the base" is APPROVED** (PO merged it, 2026-12-04;
  [05-pixel-look.md](specs/05-pixel-look.md), vision revision 5). Issues "Pixel N" in the build order of §14:
  #70 pixel base and speed, #71 mountain and background, #72 raccoon crew, #73 bear and golem,
  #74 vehicles, #75 the base, #76 menus and names, #77 clean-up.
- **#70, #71 built** ([pixel.md](notes/pixel.md)): `tools/art/` draws the sheets into `src/art/` (Endesga 32
  only); whole-pixel zoom stops; the junk mountain (30 pictures, darker deeper, lit edge, things jump and
  tumble) and the dusk junkyard. PR clips: `tools/clip.gd` + `tools/art/gif.js` (branch `clips`).
  End-of-spec crew 75-136 fps ([speed.md](notes/speed.md)).
- **#72-#74 built** (crew.js, big.js, vehicles.js): the raccoon crew with every animation of §7 (a
  smasher picture per tool, hauler carrying and pushing a cart, builder hammering and its little lives,
  daredevil, bonk, cheer, blink), the bear and the junk golem, lanes, and the vehicles (carts, truck,
  digger, catapult) with all their moves. Far away each is a dot or block in its colour.
- **#75 Pixel 6 built** (`tools/art/base.js`, [pixel.md](notes/pixel.md) "The base"): every building is
  its junk version (bathtub den, press and car crusher, drum fire, woodpile, trash-can bunks, garage,
  sorting table, crooked factory, fridge tower, boiler, Ferris-wheel fair, string lights, trophy museum
  with pedestals). Builders put each up in quarters, in scaffolding. Everything moves: smoke, flicker,
  sparks, crusher, wheel, blinking bulbs, "Z z", twinkling diamond. No glow lights left at the base.
- **#76 Pixel 7 built** (`tools/art/ui.js`, [pixel.md](notes/pixel.md) "The screen and the menus"): own
  pixel font, pixel frames and icons; money "+4/s" and statues top left; Crew / Tree / Vehicles top
  right with red badges; cards show the real sprites; pixel tree map; "+120" floats over the press.
  New names: Bear, More dens, Trash-can bunks, Car crusher, Garage (era 2), String lights, Fridge
  tower, Boiler furnace, The fair, Junk truck. No "gremlin" on screen (`test_26`); ids are unchanged.

- **#77 Pixel 8 built** ([pixel.md](notes/pixel.md)): nothing glows any more (`test_27`). The blob,
  lights, felt and glow code are gone; hit chips, dust rings, confetti and the fist's ring are palette
  pixels; a held thing shakes by whole pixels. A real spec 04 save (`tests/data/spec04_save.dat`) loads
  and plays on (`test_11`). Steadied `test_05` and `test_25`. **Spec 05 is fully built.**

## Next step

1. **PO playtest at the end of spec 05** (its §17 questions). Still open from spec 04 (§18): income on the
   long road, best tree node, builders and worship, big gremlin and golem strength, heavy things, the clock,
   trucks, diggers and catapult as big moments, era 3 length (~63 min), smooth with a huge crew?
2. #26 recorded sounds.

Offered wild ideas, parked for the machine age (PO preferred eras, 2026-11-30): (A) giant mallet gremlin,
(B) bomb gremlins, (C) magnet balloon, (D) conveyor belt home, (E) wrecking ball made of a gremlin, (F) moon
pull, (H) gremlin tower. (G) golden things went into spec 04's finds.

- Only builders worship: haulers and smashers never idle.
  New things that must survive closing: see [saving.md](notes/saving.md).

## Open points

- Assumed, not explicitly confirmed: side view. (Buttons as money: replaced by diamonds, 2026-11-30.)
- Tool levels: the little mallet is level 0, so the three bought levels are big mallet, pickaxe, drill.
- With many smashers, things pile up faster than haulers carry them: balance for the playtest.
- One hit makes a small slide; the catapult (#29) is what should make big ones.
- The game's name is undecided.
- Pixel art: bought helmets no longer show on the crew (only the smasher's own); carried and lying things
  are still shrunk (0.62 / 0.7), so their pixels are smaller than the raccoons'. Both left after #77.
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
