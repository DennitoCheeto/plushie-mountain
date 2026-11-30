# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-11-30_

## Where we are

- **Approved and merged:** vision revision 3 (a gremlin army, things fall) and
  [spec 03, the gremlin crew](specs/03-the-gremlin-crew.md).
- M0 (factory) and M1 (digging toy) are done.
- #23 falling things: looks good. #24 night look and teal smasher: **liked**. #25 bonks: **funny**, they stay.
  #27 orange hauler carries things home for buttons: **fun**.
- **#28 built:** a shop on the left (buttons or keys 1-6): hire smashers and haulers (up to 40 gremlins),
  helmets (3), tools (big mallet, pickaxe, drill), carts (2) and your own fist (3, a punch circle around
  the pointer). Everything shows on the gremlins. Prices in `data/shop_rules.tres`
  ([how it works](notes/crew.md)). Playtest (2026-11-30): **"feels good for a very first prototype"**.
- Big crews: only the top of a pile on the ground is drawn, which keeps 40 gremlins at full speed.

## Next step

1. **PO reviews the [spec 04 "Going big"](specs/04-going-big.md) PR** (drafted 2026-11-30, with vision
   revision 4: diamonds, the far base). Zoom and a long road, a base that grows through eras (tent,
   workshop, factory) built by pink builder gremlins, Crew / Skill tree / Vehicles menus, five branches,
   big gremlin and junk golem, trucks, catapult, digger, finds (mundane things like a shoe) that become statues: passive upgrades the gremlins worship, saving, up to 200
   gremlins, and a rule: never more than ~3 minutes to the next purchase. The PO's first answers are in
   (spec §17); waiting for approval. Reference (not to be copied): "Here Comes the Horde"; it felt good
   because the tree had **different directions** and every upgrade had **real impact**.
2. After approval: issues for spec 04's build order; step 1 is a speed check (200 gremlins and a coarse
   far-away mountain for zoom). #29 and #31 get re-scoped to spec 04, #30 stays.
3. #26 recorded sounds.

Offered wild ideas, parked for the machine age (PO preferred eras, 2026-11-30): (A) giant mallet gremlin,
(B) bomb gremlins, (C) magnet balloon, (D) conveyor belt home, (E) wrecking ball made of a gremlin, (F) moon
pull, (H) gremlin tower. (G) golden things went into spec 04's finds.

- Unused so far: `TreasureBook` (its lines still speak of plushies), `Sparkle`, `Sounds.FOUND` / `DONE`;
  spec 04's finds can reuse them. Nothing is saved yet (not in spec 03).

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
- **New direction (2026-11-30), not specced yet:**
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
