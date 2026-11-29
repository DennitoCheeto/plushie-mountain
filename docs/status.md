# Status & handoff

> Read this at the start of every session. **Keep it under one page.** Update it in the same PR as the work.

_Last updated: 2026-11-29_

## Where we are

- **Approved and merged:** vision revision 2 and [spec 02, the first bite](specs/02-the-first-bite.md).
- M0 (factory) and M1 (digging toy) are built. The toy is in the "latest" release.
- **M1 playtest:** the PO was not a big fan: you only move things around. The fun is **removing** what is there
  and getting stronger. The goal is now removing 100% of a MASSIVE mountain, by hand first, later with
  helpers and machines. The PO did not judge the tools, sounds or felt look in detail.

## Next step

Build M2, issues **#13-#17** in order. Start with **#13** and treat it as the risk check: can a huge solid
mountain stay smooth and still look massive? Measure on the PO's PC before building #14-#17, and tell the PO.

- Reuse: `src/things` (ThingKind, ThingBook, TreasureBook, ThingMesh), `src/audio`, `src/village/pip.gd`.
- Replace: the loose physics pile (`src/pile`), the four tools (`src/tools`) and the 3-item quest. Delete them
  and their tests when the new mountain replaces them.

## Open points

- Assumed in vision rev 2, not explicitly answered: digging from the side; a bag that fills and empties with
  one click. The PO merged it.
- The PO asked whether 2D still works: yes; first person 3D would feel bigger but costs far more.
- Art style (felt) and the game's name are undecided.

## PO direction

- It must be what people love; make removing feel cool. Money doesn't matter.
- Explain in plain language. The PO likes being offered several ideas.
- **Start new chats often to save context.**
