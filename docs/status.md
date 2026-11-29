# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-11-29_

## Where we are

- **Approved and merged:** vision revision 2 and [spec 02, the first bite](specs/02-the-first-bite.md).
- M0 (factory) and M1 (digging toy) are done. The toy's code is deleted.
- **#13 built:** a massive solid mountain, hold to remove, buried things say why, honest percentage
  ([numbers](notes/mountain.md)). **#20:** pulling takes 0.15 s, the wobble moves every drawn frame.
- **Mountain playtest:** looks massive. Too slow. Pulling from the bottom does nothing, it feels static.
  Sound is weak, graphics are not satisfying. Possibly some stutter.

## Next step

1. Product owner decides on **spec 03, removing feels great** (open spec PR): falling things, look, sound.
2. Build spec 03. **#14-#17 wait** until removing feels good.

- Pull time, cell and thing size are in `data/mountain_rules.tres`.
- Unused so far, meant for later tickets: `TreasureBook`, `Sparkle`, `Sounds.FOUND` / `DONE` (#17).
- Z (look further) goes away when the real zoom-out arrives (#17). Nothing is saved yet (not in spec 02).

## Open points

- Assumed in vision rev 2, not explicitly answered: digging from the side; a bag that fills and empties with
  one click. The PO merged it.
- The PO asked whether 2D still works: yes; first person 3D would feel bigger but costs far more.
- The game's name is undecided.
- Stutter: an empty Godot window on the PO's PC (144 Hz) has slow frames too (worst 15 ms, mountain 19 ms).
  Ask again after #20, and when they see it.

## PO direction

- It must be what people love; make removing feel cool. Money doesn't matter.
- Explain in plain language. The PO likes being offered several ideas.
- **Start new chats often to save context.**
