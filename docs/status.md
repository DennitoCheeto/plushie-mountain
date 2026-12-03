# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-12-03 (#50)_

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
- **#44 speed check built:** 200 gremlins: 104 fps close up, 71 at zoom 0.3, 154 far out
  ([how](notes/speed.md)). **#45:** home about three screens left of the mountain (~28 s walk), wheel zoom,
  right drag or A/D moves the view. PO (2026-12-01): "the zooming and so on works".
- **#46:** a camp (striped tent, campfire, hand-cranked junk press) turns hauled things into diamonds, the
  only money (worth per kind in `data/camp_rules.tres`). **#47:** autosave every 30 s, on closing and on
  Esc; "Start over" in a small Settings corner ([how](notes/saving.md)).
- **#48 menus and era 1 tree built:** the left shop is gone. Crew (C), Skill tree (T), Vehicles (V) open
  from buttons along the bottom; the game runs on. The tree has 13 era-1 nodes in five branches (about 30
  levels): more tents (crew room), bigger press, big mallets, harder hits, mega hit, quick feet, bigger
  baskets, helmets, bounce back, word of mouth (cheaper hires), strong fist, quick hands, shockwave.
  Carts, big gremlin, golem, trucks and so on show as dark silhouettes ("Opens in era 2/3"). Prices that
  can't be paid say "in 40 s". Balance check: era 1 takes ~16 min, longest wait 86 s
  ([how](notes/menus.md)). Prices are much lower than the old shop's (hires 5 and 8).
- **#49 builders and the workshop built:** pink builder gremlins (3, then 5) run over with planks and
  hammer every bought building up piece by piece in scaffolding (tents 10 s, bunk huts 15 s, workshop
  30 s); it only works once it stands. The workshop (era 2) opens a new tier in every branch (12 nodes:
  bunk huts, sorting table, quick builders, pickaxes, chunk hits, lanterns, pile pickers, lamp helmets,
  posters, giant fist, aftershock) and carts. Idle builders sit by the fire, wave, carry planks. Balance:
  workshop at ~18 min, era 2 bought out ~12 min later ([how](notes/base.md)).
- **#50 finds built:** about every 3.5 minutes (first after 4) an ordinary thing on the slope turns into
  a glowing, twinkling find (shoe, odd sock, rubber duck, TV remote, gnome, ...: 20 finds, 14 kinds, 6 pairs)
  with a chime and a note. Click it (even buried, even zoomed out) and it flies home; unclicked, a hauler
  brings it home once it is dug out. Either way it becomes a statue in a shrine garden along the road
  (past the bunk huts) with a lasting bonus (+10% to +40%: faster walking, more diamonds, fewer bonks, ...);
  the second of a pair makes a bigger statue of both. Idle pink builders walk over, lay flowers, bow and
  dance. "Statues: 3 / 20" under the diamonds. New You node "Sharp eyes" (era 2): finds come sooner
  ([how](notes/finds.md)).

## Next step

1. #51 (Big 8): big gremlin, factory, golem. Then #52, in spec 04's build order, without playtests in
   between.
2. **PO playtest at the milestone**, when all of spec 04 is built (its §18 questions). Things to ask then:
   does the camp look better than the old house, is income on the long road OK, which tree node felt best,
   are the builders fun to watch? Are the finds fun to collect, and is the worship nice to watch?
3. #26 recorded sounds.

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
