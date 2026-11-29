# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-11-29_

## Where we are

- M0 (factory) and M1 (digging toy) are done. The toy's code is deleted.
- **#13 built:** a massive solid mountain, hold to remove, honest percentage ([numbers](notes/mountain.md)).
  **#20:** pulling takes 0.15 s. Playtest: looks massive, but slow, static, weak sound and graphics.
- **The PO loved the "glowing squishy blobs" test scene** (outside the repo, folder `GremlinBlobTest` on the
  PO's desktop) and wants an army that gets machines, better tools and helmets.
- The spec PR for **vision revision 3** and [spec 03, the gremlin crew](specs/03-the-gremlin-crew.md) is open.

## Next step

1. Product owner merges the spec PR (or asks for changes).
2. Create issues from spec 03 section 7; close the old plushie issues #14-#17.
3. Build step 1: falling things, speed check first.

- Pull time, cell and thing size are in `data/mountain_rules.tres`.
- Test scene speed on the PO's PC: about 110 fps with 8 gremlins, 75 with 30, 50 with 60. Draw gremlins and
  mountain in batches in the real game.
- Z (look further) stays until a real zoom-out exists. Nothing is saved yet.

## Open points

- The PO asked whether 2D still works: yes; first person 3D would feel bigger but costs far more.
- The game's name is undecided.
- Stutter: an empty Godot window on the PO's PC (144 Hz) has slow frames too (worst 15 ms, mountain 19 ms).
  Ask again after #20, and when they see it.

## PO direction

- It must be what people love; make removing feel cool. Money doesn't matter.
- Explain in plain language. The PO likes being offered several ideas.
- **Start new chats often to save context.**
