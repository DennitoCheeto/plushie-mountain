# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-12-13 (spec 07 step 12, old saves and the final speed check, #124)_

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

## Spec 06 playtest (PO, 2026-12-08): accepted

- **Loved:** "feels damn amazing and cool to play"; the mountain FEELS MASSIVE; the conveyor belt is
  AMAZING, two belts already great; statues in front of the museum (a bit busy there).
- **Speed (must fix first):** late game down to **10-12 fps**; lag when using the fist and when zooming.
- **Hauling balance:** 1 smasher + 11 haulers and still "haulers can't keep up"; 32 haulers, 1 smasher,
  3 bears and more haulers add nothing noticeable; the belt can't keep up with what is hauled.
- **Digging:** the player's fist does most of the work, the crew too little: focus on the diggers.
  Armchairs/big things are still super hard to break and block everything. Golems underwhelming (they
  hop, nothing happens). The digger is useless without a free truck.
- **Pace:** sometimes too fast (animations, movement); bought 5-10 tree nodes at once at times.
- **Clarity:** zoom in the skill tree; a proper box for a node's text; a toast at the top when a find
  comes home saying what it does, and a way to view the statues; belt sign hard to read (higher?);
  too much screen shake; an onboarding raccoon mascot that explains the start and each new milestone.
- **Bug:** underground, workers and bears walk on air (no floor drawn under them).
- **Ideas:** belts earlier but slower; more belt upgrades, e.g. tunnels to the bottom levels; assign
  workers to levels; fire/re-assign workers (crew space is limited); worker roles and upgrades; living
  quarters in the base that grow richer as you play, a "plot": help the raccoons get rich and build an
  insane city.

## Next step

1. **Spec 07 is fully built, waiting for the PO playtest** ([07-smooth-and-fair.md](specs/07-smooth-and-fair.md), choices 1A-4A), issues
   #113-#124, one per §14 step. Done (details in the notes):
   - #113 speed: the PO's late save from 6 to 56-104 fps ([speed.md](notes/speed.md)); #124 brought
     the last stops over 60. The PO's save copy lies
     outside the repository (`Desktop/po-saves`), never committed.
   - #114 a floor under every level, calm crew shake + slider, the belt sign high and readable.
   - #115 the flow bar Dig > Carry > Lift > Belt > Press, the limit red, links open menus ([guide.md](notes/guide.md)).
   - #116 pile limits per face, "PILE FULL" sign, smashers break big things or carry ([crew.md](notes/crew.md)).
   - #117 big things crack and break, golem craters, diggers without trucks ([mountain.md](notes/mountain.md)).
   - #118 the era 1 crank belt, motor, 2nd/3rd belts, wider belts, the junk pipe ([pit.md](notes/pit.md)).
   - #119 top speeds in the data (walk 2.2x, climb 2x, swing 0.45); past them loads grow and hits get
     stronger, builders run at the top too ([crew.md](notes/crew.md) "Top speeds"). Old-era tree nodes cost
     1.5x in era 2, 2x in era 3; era 2 prices spread out. The balance check also fails if more than 3 tree
     nodes cost 30 s of income or less at once (from the workshop on), or if from 45 min the crew knocks
     loose under 75 % next to a busy fist ([menus.md](notes/menus.md), [pit.md](notes/pit.md) "#119").
   - #120 the tree zooms with the wheel (crisp pixel stops) and drags; a framed box beside the node says
     what it does now and next and its price, never covering it ([menus.md](notes/menus.md)).
   - #121 a find that lands slides a message in at the top (picture, name, what it gives); the museum,
     the statue counter, the message or M open the statue list; statues in two tidy rows, the back row
     on a stone wall, the string lights moved past the garden ([finds.md](notes/finds.md)).
   - #122 the Foreman: an old raccoon (white hard hat, clipboard) walks in bottom left with a speech
     bubble and explains the start and each big step once; click for the next line, "Close", hides
     while a menu is open, a settings switch; old saves are not explained again ([guide.md](notes/guide.md)).
   - #123 crew control: "- Send one away" on each Crew card (half its last price back, it waves and walks
     off, the first smasher and hauler stay); a Levels tab pins a number of smashers, haulers or bears to
     a level, the rest are spread as before; pins are saved ([crew.md](notes/crew.md) "Crew control").
   - #124 a real spec 06 save (41,930 loose things) loads and plays on ([saving.md](notes/saving.md)); the
     fist sped up; the PO's late save runs 61-131 fps at every stop, 64 with the fist, no frame over 50 ms
     when punching or zooming ([speed.md](notes/speed.md)).
   **Next:** the spec 07 playtest by the PO (questions in spec §17).
2. Later: the raccoon city / "BIG massive machine" direction, and #26 recorded sounds.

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
