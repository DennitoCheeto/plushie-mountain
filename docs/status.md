# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-12-08 (#97 base upward)_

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

## Spec 05 playtest (PO, 2026-12-06): accepted

- Looks like a real game and is fun. Zoom steps fine for now. Menus fit. Smooth with 2 bears, 3 smashers,
  13 haulers. Best node: worker speed (first big pump). Some waiting, acceptable. Got as far as the truck.
- **The mountain runs out.** The grid holds ~48k things (400 x 120) but the counter counts against 50 million
  (`total_things`): almost gone at 0.0176%. Walks to the face grow longer and longer; hauling is the bottleneck.
- Crew is too cheap late (new ones ~10 diamonds at 170/s).
- Stuck at heavy things: workers idle, unclear how to get a bear or the drill.
- Tree needs icons and visual clarity; big unlocks (e.g. Garage) as larger milestone nodes.
- The fist is hard to aim even when upgraded: needs pixel-perfect hits.
- Raccoon walk could be better; the base should grow upward too, not only wider.

## Next step

1. **Spec 06 "The pit, lifts and belts" is APPROVED** (PO, 2026-12-06; choices 1A, 2A, 3A,
   4A, 5A; [06-the-pit.md](specs/06-the-pit.md), PO merged #87). Issues "Pit N" in the
   order of §15: #88 big world and speed, #89 shaft, levels and ladders, #90 lift, #91 belts,
   #92 never stuck, #93 fist area, #94 tree icons, #95 balance, #96 walk, #97 base upward, #98 old saves.
   - **#88 built** ([mountain.md](notes/mountain.md) "The pit and the big world"): 2,023,170 real things
     (mountain 600 tall, pit 600 deep, 1800 wide), honest counter, small fast saves, far view on the
     graphics card (`tools/far_check.gd`), 92-202 fps at every stop ([speed.md](notes/speed.md)).
     Spec 04/05 saves start the new mountain (the rest stays) until #98.
   - **#89 built** ([pit.md](notes/pit.md)): the shaft in the hard ground at the foot, Level 1-6 in the
     Dig branch (builders dig the shaft down to each), plank walkways per level, ladders (2 climbers
     each; builders put up more when raccoons wait, take unused ones down; More ladders, Quick
     climbing in Haul), the crew spread by work every 4 s (`Foreman`), haulers climb with their loads.
     Bears and golems stay on the ground until the lift.
   - **#90 built** ([pit.md](notes/pit.md) "The lift"): "The lift" in the Haul branch (era 2; again for
     a second one), Fast winch, Bigger platform. Builders hang it in a well left of the ladders with a
     stop per level; haulers below drop loads at the stop, it carries 8 per trip up and tips them out
     for the ground haulers; bears ride it to their level. "3/8" sign on the platform.
   - **#91 built** ([pit.md](notes/pit.md) "Conveyor belts"): "Conveyor belt" (era 2; again for a
     second), Faster belts, Belts along the levels and Longer belts (era 3) in the Haul branch. Builders
     lay a belt from left of the lift wells to the press; the lift and the ground haulers leave loads
     at its start; "3/s" sign, a growing pile when full. In era 3 belts run from near each level's face
     to the lift stop, lengthened as the face moves, taken down when unused.
   - **#92 built** ([guide.md](notes/guide.md)): a smasher or bear with nothing to hit moves at once
     to a level with work; hints when the crew is blocked (heavy things, crowded faces, haulers behind,
     a full belt) with an arrow at the menu and the card or node blinking inside; the "Next" line
     under the counter (next big step, price, wait; click opens the tree there). Save code moved out
     of `main.gd` into `GameSave` (918 lines now).
   - **#93 built** ([crew.md](notes/crew.md) "The fist hits an area"): click or hold anywhere; the
     thing nearest the pointer shakes, then the punch takes what hands can take in the circle,
     nearest first. Bare hands have a small circle (40 px, 3 things); Strong fist grows it and takes
     12, Shockwave 30. A quick click still lands; heavy things shake and stay; empty air puffs.
   - **#94 built** ([pixel.md](notes/pixel.md) "The tree's icons and milestone nodes"): a pixel icon
     on every node, level in a badge; eras, levels, More ladders, the lift and belts (and Drills) are
     twice-as-big gold-framed nodes with a picture of what they open (garage: bear, factory: golem)
     and a hover list of everything they open. The map is spread 1.6x so nothing overlaps.
   - **#95 built** ([pit.md](notes/pit.md) "Balance"): the balance model knows the quarry (dig, haul,
     lift, belt; the faces move back) and checks: no single bottleneck over 10 min (longest 8.5), late
     hires 25-52 s of income (hires ×1.5 in era 2, ×2.5 in era 3), the §6 ramp. The first lift was
     weaker than the ladders: now 40 a trip at 400 px/s, belts 12/s, a third Fast winch, Faster belts
     and Bigger platform level. Digging is never the limit (10-40× what is carried): a PO question.
   - **#96 built** ([pixel.md](notes/pixel.md) "The walk"): an 8-picture walk (bob, tail and arm
     swing) that follows the way walked, so feet never slide; fast raccoons bound between steps.
     Push-off, braking and turn-round pictures; climbing from behind hand over hand; the bear holds
     the lift's rail; a hauler sets its load down at a belt or lift stop. Raccoons stand 0.1 s to turn.
   - **#97 built** ([pixel.md](notes/pixel.md) "The base grows upward"): dens stack bathtub on
     bathtub (3), bunks 3 + 2, the fridge tower gets a fridge per level (5); lower levels show a
     plank deck. The garage brings a water tower, the factory a crane, the boiler furnace a chimney
     stack. Builders climb a ladder at the dens (and the bunks' own) and ride a small lift up the
     fridge tower to build up there, and sometimes go up to sit on a level.
   - **Next: #98** old saves.
2. #26 recorded sounds.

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
