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

1. **Draft a spec for the new direction** (see PO direction, 2026-11-30): ramp-up, more room and zoom,
   separate menus (skill tree, hiring new kinds, vehicles), a factory that turns trash into diamonds, a
   nicer home. Reference the PO loves (not to be copied): "Here Comes the Horde" (Steam app 5066010), an
   incremental auto-battler: gold during a level buys buildings that send more soldiers, souls between
   levels unlock new unit types and "hundreds of upgrades"; tens of thousands of units. Its store page does
   not show the tree itself. PO (2026-11-30): it felt good because the tree had **different directions** and
   every upgrade had **real impact** and clearly improved things. **One currency** (diamonds) is enough: we
   have no battles or runs. No prestige for now; maybe later different, **bigger mountains** as levels
   (just an idea, not for this spec).
2. #26 recorded sounds.
3. The PO wants **wilder upgrade ideas**: several were offered in chat (2026-11-29, listed below), plus
   cranes and assembly lines for the late game. What they pick goes into a spec PR for their approval;
   nothing wild is approved yet.
4. Then step 4 (#29 catapult, #30 heavy things, #31 clock).

Offered wild ideas: (A) giant mallet gremlin, (B) bomb gremlins, (C) magnet balloon, (D) conveyor belt home,
(E) wrecking ball made of a gremlin, (F) moon pull, (G) golden things, (H) gremlin tower.

- Unused so far: `TreasureBook`, `Sparkle`, `Sounds.FOUND` / `DONE`. Nothing is saved yet (not in spec 03).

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
