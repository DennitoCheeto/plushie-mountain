# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-11-29_

## Where we are

- **Approved and merged:** vision revision 3 (a gremlin army, things fall) and
  [spec 03, the gremlin crew](specs/03-the-gremlin-crew.md).
- M0 (factory) and M1 (digging toy) are done.
- #23 falling things: looks good. #24 night look and teal smasher: **liked**. #25 bonks: **funny**, they stay.
  #27 orange hauler carries things home for buttons: **fun**.
- **#28 built:** a shop on the left (buttons or keys 1-6): hire smashers and haulers (up to 40 gremlins),
  helmets (3), tools (big mallet, pickaxe, drill), carts (2) and your own fist (3, a punch circle around
  the pointer). Everything shows on the gremlins. Prices in `data/shop_rules.tres`
  ([how it works](notes/crew.md)). The moon moved right to make room. **Needs a playtest.**
- Big crews: only the top of a pile on the ground is drawn, which keeps 40 gremlins at full speed.

## Next step

1. **Playtest #28:** is buying fun, does each purchase feel like something, too many bonks with a big
   crew, can you still see what is going on, any slow frames (F3)?
2. Then #26 recorded sounds.
3. The PO wants **wilder upgrade ideas**: several were offered in chat (2026-11-29, listed below), plus
   cranes and assembly lines for the late game. What they pick goes into a spec PR for their approval;
   nothing wild is approved yet.
4. Then step 4 (#29 catapult, #30 heavy things, #31 clock).

Offered wild ideas: (A) giant mallet gremlin, (B) bomb gremlins, (C) magnet balloon, (D) conveyor belt home,
(E) wrecking ball made of a gremlin, (F) moon pull, (G) golden things, (H) gremlin tower.

- Unused so far: `TreasureBook`, `Sparkle`, `Sounds.FOUND` / `DONE`. Nothing is saved yet (not in spec 03).

## Open points

- Assumed, not explicitly confirmed: buttons as the money; side view.
- Tool levels: the little mallet is level 0, so the three bought levels are big mallet, pickaxe, drill.
- With many smashers, things pile up faster than haulers carry them: balance for the playtest.
- One hit makes a small slide; the catapult (#29) is what should make big ones.
- The game's name is undecided.
- Stutter: an empty Godot window on the PO's PC (144 Hz) has slow frames too (worst 15 ms). Ask when they see it.

## PO direction

- **The upgrades are what matters most.**
- After 2-3 hours it should **go insane**: one **BIG massive machine** you build and keep making crazier
  (assembly lines, cranes). Hauling grows: by hand, then cars, then planes (2026-11-29). A future spec,
  not approved yet; #28's carts are the first step on that road.
- It must be what people love; make removing feel cool. Money doesn't matter.
- Explain in plain language. The PO likes being offered several ideas.
- **Start new chats often to save context.**
