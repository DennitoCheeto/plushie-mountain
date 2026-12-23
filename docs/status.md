# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-12-23 (spec 08b: #176-#184 done; next #185)_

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

## Earlier playtests (PO): all accepted

- **Spec 05, 2026-12-06:** looks like a real game and is fun. What was raised became spec 06.
- **Spec 06, 2026-12-08:** "feels damn amazing and cool to play"; the mountain FEELS MASSIVE; the conveyor belt
  is AMAZING. What was raised became spec 07. Ideas still open from then: worker roles and upgrades; living
  quarters that grow richer as you play; a plot: help the raccoons get rich and build an insane city.

## Spec 07 playtest (PO and a first-time player, 2026-12-13): accepted

Accepted by the PO "with the feedback and changes I proposed".
**All feedback, numbered, with causes: [02-spec-07-playtest.md](research/02-spec-07-playtest.md).** In short:
the whole tree was bought in about an hour; one smasher still needs far too many haulers (about 30 at the
start); belts and levels reach only a small part of the mountain; the tree and the first minutes are unclear;
some things look wrong (two suns, long arms, a flashing card); wanted: stats, village, decorations, title
screen, music.

## Next step

1. **Spec 08** ([08-fair-work-and-depth.md](specs/08-fair-work-and-depth.md)) is approved (PO, 2026-12-13): issues
   #141-#154, "Fair 1" to "Fair 14", built in that order.
   - Done: #141 quick fixes for the eyes (arrow instead of a flashing card, one sun, road levels, the belt's heap).
   - Done: #142 the tree side by side: the PO picked 5A, one map with named areas, and it must be expandable (spec 08
     §6 "Room to grow"); built in #151. The pictures are in a comment on #142.
   - Done: #143 the balance check learns: targets with switches in `data/balance_targets.tres`, all off at first
     ([pit.md](notes/pit.md) "Targets" says which step reaches which).
   - Done: #144 the Work page, a tab in the Crew menu ([crew.md](notes/crew.md)). It showed why people are twice as
     fast as the model: above 5,000 loose things the rest is pressed and **paid without being carried**.
   - Done: #145 fair work: wheelbarrows from the start, weaker hits, heaps instead of the sign, 2-5 haulers per
     smasher while the belt is near (until about minute 50; after that the belts are too short: #149). The crew's
     part of the hole above is closed, and full belts and lift stops send haulers on by foot ([pit.md](notes/pit.md)
     "Back-pressure"). The tree lasts 1.8 h in the model.
   - Done: #146 the fist's stamina: 8 s of full punches, 6 s of rest, a bar under the pointer, three new tree nodes
     ([crew.md](notes/crew.md) "Stamina"). Rested it is worth about 10 smashers, tired about 1, and the fist's part
     of the hole above is closed in normal play.
   - Done: #147 golems: they jump down the shaft to where the most work is, bring down whole walls, pack full piles into
     bundles, and cost 1,100 instead of 3,000 ([crew.md](notes/crew.md) "Golems").
   - Done: #148 the Machines menu: a card each for the shaft, lift, belts, pipe and vehicles, a click on a machine opens
     its card, the pit's places are "Depth 1" and so on, old saves keep everything ([machines.md](notes/machines.md)).
   - Done: #149 belts to the far end: 18 levels of Depth belts, the last one reaches the last column; a belt that is too
     short says how much further the face is; `walk` is switched on ([pit.md](notes/pit.md) "Belts to the far end"). The
     game got shorter (tree 1.4 h in the model, the lift is the limit): #152 answers that.
   - Done: #150 depths to the bottom: depths 7-12 are giant (88 rows each) and the last floor is the bottom of the pit;
     raccoons ride the lift on long ways; 65-104 fps at the bottom ([pit.md](notes/pit.md) "Giant depths").
   - Done: #151 the tree as one map with named areas: names and prices at every zoom, lines that draw themselves, NEW
     marks, the Foreman explains it, hints name their place; 280 fps while dragging instead of 90. New nodes, eras and
     areas are only data, tested with 40 nodes per area ([menus.md](notes/menus.md) "The map of the tree").
   - Done: #152 length and prices: the tree lasts 3.2 h in the model, the last purchase is at 3.6 h and the mountain is
     empty after 3.7 h, longest wait under 2 min, with and without a busy fist; every target is switched on. New nodes:
     Packing drill, Power naps, Diamond polisher. Scenario tests load faster than the game (`GearKit.QUICK_LOAD`)
     ([pit.md](notes/pit.md) "Length and prices"). The spec said 4-5 h until empty; the PO accepted 3.7 h
     (2026-12-16): don't stretch it unless asked.
   - Done: #153 the arms redrawn: raccoons, the Foreman and the bear raise their paws beside the head instead of on
     long poles; the art tool refuses an arm longer than normal ([pixel.md](notes/pixel.md) "Arms have a normal length").
   - Done: #154 old saves and the final speed check: a real spec 07 save with the **whole tree bought** loads with
     nothing lost ([saving.md](notes/saving.md) "Saves from spec 07"); with everything bought and 200 raccoons,
     96-145 fps at the bottom of the pit and 99-117 with the belts at full length ([speed.md](notes/speed.md)).
   - **Played by the PO (2026-12-16 to 12-19). All feedback, 25 points with causes:
     [03-spec-08-playtest.md](research/03-spec-08-playtest.md).** The biggest: upgrades feel like putting out fires
     (each one only moves the bottleneck along smash > carry > belts > lift > press); the fist is weak for long
     stretches ("too much lies around"); too much clutter at the mountain. Praise: the Quake fist is "INSANE fun".
     Decided: remove the puddle for a better ground texture; "Send one away" stays. **Spec 08 accepted by the PO
     (2026-12-19).** Next, one at a time ("rather make it good than hasty"): **spec 08b** from this feedback, starting
     with the biggest point; then spec 09 (draft with the PO's choices in PR #172, still needs its pictures and name
     check).
   - **Spec 08b approved** (PO merged #175, 2026-12-19; [08b-progress-not-fires.md](specs/08b-progress-not-fires.md)):
     **1A** machines keep up, the crew balances itself; **2A** the hand grabs junk; ground **A** packed earth. The model
     shows the cause of the fires: 275 of 367 purchases raise the income by under 2 % when bought, and the slowest link
     changes 19-23 times a game. Issues **#176-#185, "Pays 1" to "Pays 10"**, built in that order (spec §11; step 3,
     the ground pictures, was done before).
     - Done: #176 bugs and small things: no world zoom behind a menu, no "Affordable now" under a grey button, the
       locked golem a dark silhouette like the bear, a bonked hauler keeps its load, the Depths tab and pins are gone
       (old saves' pins are ignored), the tree's area buttons hide while the tree fits ([menus.md](notes/menus.md)
       "Small rules", [crew.md](notes/crew.md) "Crew control").
     - Done: #177 the balance check learns "every purchase pays off": target `pays` (2 % more flow or income, or opens
       something new), off until #178-#179 reach it; the old `bottleneck` target is gone. Today 239 of 368 purchases
       miss it ([pit.md](notes/pit.md) "Targets").
     - Done: #178 machines keep up: a full belt, lift stop or pipe grows by itself (a lane, a belt, a bigger platform, a
       stronger pump; builders come, a board rises, the card says so; saved). New target `keep_up` (on): in the model a
       machine holds junk back 3 s at most. Carrying is now the limit, so the game got shorter (empty 3.3 h) and `empty`,
       `hires`, `step` are off until #184. Belt, lift and pipe levels now pay little: #184 must answer that
       ([pit.md](notes/pit.md) "Machines keep up").
     - Done: #179 the crew balances itself: smashers and bears help carry from half a pile on, haulers with nothing to
       carry dig with bare paws ([crew.md](notes/crew.md) "The crew balances itself"); every hint names the same next
       thing ([guide.md](notes/guide.md) "One voice"). **Not done: the target `pays` is still off** (223 of 368 miss: one
       raccoon among 200 can't bring 2 %); it must not get worse (`pays_misses`), #181 and #184 finish it. The game is
       shorter again until #184 (empty 3.0 h). **Decided by the PO (2026-12-20): late in the game one purchase hires a group**
       (for example 5 raccoons at once for a bigger price); built in #184.
     - Done: #180 the payoff made visible: after a purchase "+14 a second home" rises from the card and, once the menu is
       closed, from the place in the yard; a machine that grew lets the waiting heap rush home at 4 times the speed; the
       Work page draws the income of the last 10 minutes ([guide.md](notes/guide.md) "The payoff made visible"). Late
       hires still show small numbers until #184 hires in groups.
     - Done: #181 the fist is always useful: no more "Let the haulers catch up"; on a big pile it grabs a handful and throws
       it onto the nearest belt or lift stop, or into the press; a crack more per fist level (top fist: 3 punches), two
       things deep, walls crumble into a slope; stamina 6 s of punching, 12 s of rest; the Quake fist costs 14,000 in era 2,
       "Mega quake" follows in era 3 ([crew.md](notes/crew.md) "The fist grabs"). Next to a busy fist the tree lasts just
       2.5 h: a stronger fist needs #184's prices first. The new-statue message names the right key (S).
     - Done: #182 easy to read at the mountain: one small board per belt (point at its start for the details), the heap
       stays in front of the face, the mountain has a clear edge, the road follows the digging, a thin metal walkway, belts
       on rollers, packed earth at every depth instead of the puddle, finds twinkle ([pit.md](notes/pit.md) "Signs",
       [pixel.md](notes/pixel.md), [mountain.md](notes/mountain.md) "A clear edge"). It costs no speed; the scripts grew about
       3 ms a frame since #154 (from #178-#181), every stop still 60 fps or more ([speed.md](notes/speed.md) "Easy to read").
     - Done: #183 belts get loaded: the real cause of empty belts was the lift (one stop a trip, its platform grew until
       it overflowed); now it picks up on the way up. Haulers put loads on the belt beside them, 20 % of what comes loose
       falls onto a belt that reaches its face, the first 8 hires cost 60 % (first 5 min: +35 % income), the paved road is
       cheaper, builders lay it and raccoons are faster on it ([pit.md](notes/pit.md) "Belts get loaded"). The tree is
       2.4 h next to a busy fist: `length` allows 2.3 h until #184.
     - Done: #184 length and prices: from 40 raccoons one purchase hires 9; decided by the PO (2026-12-22): a purchase
       also counts when its own job gets 2 % better, and lift, belt and pipe levels make junk pay 2.5 % more. `pays`
       and `empty` are on. **PO (2026-12-23): keep the pace, a game of about 3 h** (empty 3.0 h, 2.8 h next to a busy
       fist; lift at 25 min, factory at 1 h 15) ([pit.md](notes/pit.md) "Length and prices, hiring in groups").
     - Next: #185 final speed check and old saves, then the PO plays spec 08b.
   Order agreed by the PO (2026-12-13): spec 08 work, depth and the tree (A, B, D);
   spec 09 a warm welcome: guided start, Foreman quests, title screen, options, music, sounds (C, F, #26);
   spec 10 the village and decorations (E).
2. Spec 07 ([07-smooth-and-fair.md](specs/07-smooth-and-fair.md)) is fully built, #113-#124; details in the
   [notes](notes/README.md). The PO's late save copy lies outside the repository (`Desktop/po-saves`), never
   committed.
3. Later: the raccoon city / "BIG massive machine" direction.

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
- **The game should become BIG** (2026-12-13): what exists up to spec 08 is only the first part. Later eras 4, 5, 6,
  maybe into space. Keep the tree, machines and eras easy to extend; no spec yet.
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
