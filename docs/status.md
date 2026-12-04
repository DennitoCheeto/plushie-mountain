# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-12-04 (spec 05 draft)_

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
- **Built so far:** #44 speed check (200 gremlins: 104 fps close up, 71 at zoom 0.3; [speed.md](notes/speed.md)),
  #45 long road and zoom (PO: "the zooming and so on works"), #46 camp and press turning hauled things
  into diamonds, #47 autosave and "Start over" ([saving.md](notes/saving.md)), #48 Crew / Skill tree /
  Vehicles menus with the era-1 tree and the balance check ([menus.md](notes/menus.md)), #49 pink
  builders putting up every building and the workshop era ([base.md](notes/base.md)), #50 finds that
  become statues the builders worship ("Statues: 3 / 20"; [finds.md](notes/finds.md)).
- **#51 big gremlin, factory and golem built:** big gremlins (purple, era 2, Crew menu) are 2.6 times
  as big, slow, and tear a chunk of ~10 things from 4 rows out of the front, so the slope slides; "Heavy
  hitters" makes chunks bigger. The factory (crooked junk tower with chimney, era 2 node after Quick
  builders) is put up by the builders and opens era 3 everywhere: gremlin flats (room up to 200),
  junk furnace, drills, jackhammers, paved road, back racks, rumbling stomps, gremlin fair, quake fist.
  Junk golems (green, era 3) come out of the factory door and stomp loose a circle at the foot of the
  mountain; never bonked. Deep thud sound. Hires now grow by 1.15 each (room limits the crew).
  Balance: workshop ~15 min, factory ~34, era 3 bought out ~71, longest wait 151 s
  ([how](notes/crew.md)).
- **#30 heavy things built:** suitcases and armchairs (about 1 in 80 things, none in the first 4
  columns) are drawn big. Hands only shake them ("Too heavy! A big gremlin or a drill can break it."),
  small smashers dig around them, so they gather at the foot; a big gremlin, a smasher with the drill or
  a golem breaks them loose with a crack. Worth 15 and 20 diamonds ([mountain.md](notes/mountain.md)).
- **#31 grandfather clock built:** it stands on top of the slope from the first screen (big, upright),
  slides down as you dig, and is heavy. When it comes down: three bongs, confetti, and the whole crew
  (builders too) jumps and cheers for 3.5 s, then everyone goes back to work. Worth 200 diamonds.
- **#52 trucks and digger built** (Vehicles menu, era 3, [vehicles.md](notes/vehicles.md)): trucks
  (bought one at a time, up to 8) drive to the pile, the gremlin driver throws things in, then they
  honk, drive home and tip the bed into the press; several form a convoy and queue. Levels for all:
  bigger bed, turbo engine, giant bed. Diggers (up to 4, need a truck) scoop the pile straight into
  "their" truck; levels: bigger buckets. Balance: everything bought at ~90 min, longest wait 151 s.
- **#29 catapult built** (Vehicles menu, era 3, up to 3): it winds back and flings its own red daredevil
  gremlin high up the slope; the landing blasts a crater (things pour down to the foot) and the steep
  edges start a slide. Levels: longer arm (bigger crater, further up), spring winch (reloads twice as
  fast). Model: everything bought at ~95 min, longest wait 151 s.
- **#65 speed done:** the end-of-spec crew with 3 catapults now runs at 79 fps (zoom 1), 81 (0.6),
  63 (0.3, the tightest) and 107 (0.1), was 41-46. The quake fist no longer freezes the game for a
  moment. Big avalanches still give a few slow frames at zoom 0.3 ([speed.md](notes/speed.md)).

## Next step

0. **Spec 05 "Pixel look, raccoons and the base" is a DRAFT** ([05-pixel-look.md](specs/05-pixel-look.md),
   with vision revision 5). The PO decided on 2026-12-04, from samples: pixel art in Endesga 32 at dusk,
   raccoons instead of gremlins (bear for the big worker, golem stays), a base built from junk, zoom in
   steps, Claude draws every sprite with a script (PNGs, Pixelorama to touch up). **Animations must work.**
   Once the PO merges it: issues "Pixel N" in the build order of §14, step 1 first (speed check).
   The sample tool is outside the repo: `Desktop\pixel-samples\make-samples.js` (v3 copy in `v3\`).
1. **PO playtest at the milestone**: all of spec 04 is built (its §18 questions). Things to ask then:
   does the camp look better than the old house, is income on the long road OK, which tree node felt best,
   are the builders fun to watch? Are the finds fun to collect, and is the worship nice to watch? Do the
   big gremlin and the golem feel strong? Too many or too few heavy things?
   Is the clock easy to spot, and does its fall feel like a big moment?
   Are the trucks and diggers fun to watch? Does the catapult feel like a big moment?
   Is era 3 the right length (~63 min in the model)?
   Also: does it feel smooth with a huge crew, zoomed out to 0.3?
2. #26 recorded sounds.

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
