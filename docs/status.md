# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-12-08 (#98 old saves and final speed check: spec 06 fully built)_

## Where we are

- **Spec 04 "Going big" is fully built** (#44-#52, #29-#31, #65): long road and zoom, camp and diamonds,
  saving, menus and tree, builders and eras, finds and statues, big gremlin, factory and golem, heavy things,
  the clock, trucks, digger, catapult. Details: the notes in [docs/notes](notes/README.md).
- **Spec 05 "Pixel look, raccoons and the base" is fully built and accepted** (#70-#77, PO playtest
  2026-12-06): pixel art from `tools/art/` (Endesga 32), whole-pixel zoom stops, the raccoon crew, bear,
  golem, vehicles, the junk base, pixel menus and font, nothing glows ([pixel.md](notes/pixel.md)).
- **Spec 06 "The pit, lifts and belts" is fully built** (#88-#98, [06-the-pit.md](specs/06-the-pit.md)):
  - #88 the big world: 2,023,170 real things (mountain 600 tall on a pit 600 deep, 1800 wide), an honest
    counter, far view on the graphics card ([mountain.md](notes/mountain.md)).
  - #89-#91 the shaft and Level 1-6, ladders, the lift (a stop per level, bears ride it), conveyor belts
    home and along the levels ([pit.md](notes/pit.md)).
  - #92 never stuck: idle smashers move to work, hints with arrows, the "Next" line ([guide.md](notes/guide.md)).
  - #93 the fist hits an area ([crew.md](notes/crew.md)); #94 tree icons and big gold milestone nodes.
  - #95 balance: no bottleneck over 10 min, late hires 25-52 s of income ([pit.md](notes/pit.md) "Balance").
  - #96 the 8-picture walk, climbing, riding; #97 the base grows upward ([pixel.md](notes/pixel.md)).
  - #98 old saves: a spec 04 or 05 save loads into the big world, dug as it was, everything kept, and
    what was removed still counts (`OldSave`, [saving.md](notes/saving.md)). Final speed check with
    200 workers, lifts and belts running and slides: 70-110 fps average at every stop; the slowest 1 %
    of frames dip below 60 in avalanches, as at the end of spec 05 ([speed.md](notes/speed.md)).

## Spec 05 playtest (PO, 2026-12-06): accepted

- Looks like a real game and is fun; menus fit; smooth with a small crew. Got as far as the truck.
- Raised then and answered by spec 06: the mountain ran out, hauling was the bottleneck, crew too cheap
  late, stuck at heavy things, the tree needed icons, the fist was hard to aim, the walk, the base upward.

## Next step

1. **Spec 06 milestone playtest by the PO.** Play from the project with local Godot. Things to try
   (spec 06 §18): dig down the levels, the lift and belts, whether anything feels stuck, the fist, the tree,
   the walk and the base. An old save should carry on with its dug front.
2. Then: the next spec (the PO's "BIG massive machine" direction, see PO direction), and #26 recorded sounds.
Offered wild ideas, parked for the machine age (PO preferred eras, 2026-11-30): (A) giant mallet gremlin,
(B) bomb gremlins, (C) magnet balloon, (D) conveyor belt home, (E) wrecking ball made of a gremlin, (F) moon
pull, (H) gremlin tower. (G) golden things went into spec 04's finds.

- Only builders worship: haulers and smashers never idle.
  New things that must survive closing: see [saving.md](notes/saving.md).

## Open points

- Assumed, not explicitly confirmed: side view. (Buttons as money: replaced by diamonds, 2026-11-30.)
- Tool levels: the little mallet is level 0, so the three bought levels are big mallet, pickaxe, drill.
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
