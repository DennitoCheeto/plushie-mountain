# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-12-01_

## Where we are

- **Approved and merged:** vision revision 4 and [spec 04 "Going big"](specs/04-going-big.md)
  (2026-11-30): zoom and a long road, a base growing through eras built by pink builders, Crew / Skill tree /
  Vehicles menus, finds that become statues, saving, up to 200 gremlins, never more than ~3 minutes to the
  next purchase. Reference (not to be copied): "Here Comes the Horde": **different directions**, every
  upgrade has **real impact**.
- M0, M1 and spec 03 (M2) are done. #28 playtest: **"feels good for a very first prototype"**.
- **Issues for spec 04** (titles "Big N"): #44 speed check, #45 road and zoom, #46 camp and diamonds,
  #47 saving, #48 menus, era 1 tree and balance check, #49 builders and workshop, #50 finds, #51 big gremlin,
  factory, golem, #52 trucks and digger. Moved in from spec 03: #30 heavy things, #31 clock, #29 catapult.
- **#44 speed check built:** 200 gremlins (worst case, all with drills): 104 fps close up, 71 at zoom 0.3,
  154 far out (before: 15). 40 gremlins: 248 fps (before: 78). Far out the mountain is one coarse picture
  and gremlins are glowing dots. [How it was measured](notes/speed.md).
- **#45 road and zoom built:** home is about three screens left of the mountain at the end of a pebbly road
  (~28 s walk). Mouse wheel zooms around the pointer, right mouse drag or A/D (arrows too) moves the view,
  zoomed all the way out the base and the whole mountain fit. Idle haulers wait at the mountain. The fist
  works at any zoom. **Income is much slower now** (long road, still buttons): on purpose, #46 brings
  diamonds and #48 the balance check.

## Next step

1. **PO plays #44 + #45:** smoother, the long road, zoom and moving the view. Does it feel bigger? Is the
   slow income OK until diamonds come, or should the road be shorter for now?
2. Then #46 (Big 3): the camp, the junk press and diamonds; buttons gone.
3. #26 recorded sounds.

Offered wild ideas, parked for the machine age (PO preferred eras, 2026-11-30): (A) giant mallet gremlin,
(B) bomb gremlins, (C) magnet balloon, (D) conveyor belt home, (E) wrecking ball made of a gremlin, (F) moon
pull, (H) gremlin tower. (G) golden things went into spec 04's finds.

- Unused so far: `TreasureBook` (its lines still speak of plushies), `Sparkle`, `Sounds.FOUND` / `DONE`;
  spec 04's finds can reuse them. Nothing is saved yet (#47).

## Open points

- Assumed, not explicitly confirmed: side view. (Buttons as money: replaced by diamonds, 2026-11-30.)
- Tool levels: the little mallet is level 0, so the three bought levels are big mallet, pickaxe, drill.
- With many smashers, things pile up faster than haulers carry them: balance for the playtest.
- One hit makes a small slide; the catapult (#29) is what should make big ones.
- The game's name is undecided.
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
