# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-12-25 (spec 08c: #211-#214 built, #215 started)_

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

1. **Spec 08b playtest (PO, 2026-12-25): not good enough yet** (too bottlenecked). Points and causes:
   [04-spec-08b-playtest.md](research/04-spec-08b-playtest.md). Built: #176-#185.
   - **[Spec 08c "Full belts"](specs/08c-full-belts.md) in the build** (choice 1 is **A**). Done: #211 bot, #212
     steady stream, #213 belts fit the crew, #214 hiring. Open: #215 every upgrade pays, #216 red line and
     bears, #217 speed and old saves. The PO playtests once, at the end; until #215 the game is far too short.
   - **#215 is started** on branch `feat/215-every-upgrade-pays` (WIP, pushed): the pay bonus, card texts, a bot
     that hires for the short job and `tools/calibrate.gd` (prices from a timetable). Its prices are **not tuned**:
     with calibrated data the mountain lasted 1.4 h, because one growth curve per hire cannot follow income that
     rises 100,000-fold (idea: hire prices as a table of anchors in the data). Bring back the checks #214 switched
     off (end of [pit.md](notes/pit.md)) and remove the superseded `pays` and `hires` targets.
   - **Order (PO, 2026-12-25): balance, belts, hiring and pace first**; menus and screen after.
   - "Project Frog" lies in `Desktop/FroggyPond`: songs made by code (`tools/sound/lofi.js`), the frog book as a
     model for the statues menu.
2. **Spec 08 accepted** (PO, 2026-12-19; #141-#154). Its playtest, 25 points with causes:
   [03-spec-08-playtest.md](research/03-spec-08-playtest.md). The PO accepted 3.7 h then; spec 08b made it about 3 h.
3. **Order** (PO, 2026-12-13; "rather make it good than hasty", one spec at a time): spec 09 a warm welcome (guided
   start, Foreman quests, title screen, options, music, sounds, #26; approved (#172). The PO likes the three lo-fi
   test tunes (#201, 2026-12-24); game menu, options and title screen are built
   (#203, #205, at the PO's wish); the rest of spec 09 waits for the answer to the 08b playtest; music in 8-bit, playtest point 3), then spec 10 the village and decorations.
4. Spec 07 is fully built (#113-#124). Copies of the PO's saves lie outside the repository (`Desktop/po-saves`),
   never committed.
5. Later: the raccoon city / "BIG massive machine" direction.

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
