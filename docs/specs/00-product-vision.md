# 00 — Product vision: Lost & Found Mountain (working title)

Status: **revision 4, DRAFT** (with [spec 04](04-going-big.md)): diamonds from a gremlin factory replace buttons,
and the home is far from the mountain. Revision 3 (a gremlin army, things fall) was approved on 2026-11-29,
revision 1 on 2026-11-29 and revision 2 after the M1 playtest.
Based on: [`docs/research/01-incremental-market-research.md`](../research/01-incremental-market-research.md)

## 1. One sentence

An active 2D incremental game for PC: hire and equip an **army of glowing gremlins** and **remove 100%** of a
**MASSIVE** mountain of lost things, smashing along with them.

## 2. Who it is for

- The product owner and their partner. Making money is not a goal.
- Someone who wants to sit down, relax and watch a horde make something enormous disappear.

## 3. Product test

After any session, the player should be able to say:

> "We took a real bite out of that mountain, my crew is much stronger than before, and I want to see the next
> thing I can give them."

If a feature supports none of these three, it waits.

## 4. The loop

```
 smash  ->  gremlins haul it to the factory  ->  diamonds  ->  hire, upgrade, build  ->  remove more, faster
```

- **Smash:** your gremlins work on their own, and you can always knock things loose yourself.
- **Fall:** what rested on a removed thing tumbles down. Good hits start avalanches.
- **Haul:** gremlins carry loose things to their factory far away, which turns them into **diamonds**, the only
  money. Hauling grows: by hand, carts, trucks, later planes.
- **Too heavy:** big things don't budge until the tools are good enough. Breaking one is a big moment.
- **Bonk:** gremlins get knocked about, fly, and get up again. It is slapstick: you cannot lose.
- **The counter:** "Mountain removed: 0.000001%". It is always visible, only goes up, and counts what arrived home.

## 5. Getting stronger

Every upgrade changes something you can see or hear. No invisible "+5%".

- **Numbers:** more gremlins.
- **Protection:** helmets, so bonks hit less hard.
- **Tools:** mallet, pickaxe, drill and beyond.
- **Machines:** a gremlin catapult first; later things like conveyor belts, diggers, wrecking balls and
  something gloriously absurd.

Each stage removes far more than the one before, and the **camera zooms out**, so the earlier stage looks tiny
and the mountain shows how big it really is. You always have something of your own to click on.

## 6. The gremlins and the lost things

- Tiny glowing squishy blobs. Cheerful, clumsy, impossible to discourage.
- **Colour shows the job**, so the army can be read at a glance.
- The mountain is made of lost things: buttons, books, cups, boxes, later furniture and much bigger.
- The plushies of the earlier revisions are gone.

## 7. Shape of the whole game

- **3-6 hours to 100%, with a real ending.**
- Something new every 10-15 minutes: a tool, a machine, a gremlin job or a giant object.
- **The big question:** why is there a mountain of lost things, and what is at the very bottom?

## 8. Principles

1. **Removing must feel good** before anything else is built.
2. **Chill:** no timers, no fail state, no enemies. Gremlins are never lost.
3. **No forced resets, no waiting walls, no required fast clicking** (holding the mouse button works).
4. **Honest percentage:** it counts what really arrived home, and reaching 100% means empty.
5. **Never lose progress:** autosave.
6. **Readable chaos:** however big the army, you can see what is going on.

## 9. Look, sound and tech

- **2D, side view:** the mountain on one side, the gremlin factory far away on the other. The player zooms in
  and out.
- **Glowing squishy blobs at night**, art drawn in code, nothing bought.
- Every material has its own sound (recorded CC0 sounds or made in code).
- **Godot 4.7.2, GDScript with static typing**, Windows build. Same factory as Stuffed.
- Things fall. A far-away part is drawn and counted in larger chunks, so the mountain can be enormous.

## 10. Not in the first version

Steam release, multiplayer, controller support, progress while the game is closed, prestige, a second
mountain, translations.

## 11. Milestones

| | Milestone | Question it answers |
|---|---|---|
| M0 | Factory setup (done) | - |
| M1 | Digging toy (done; result: moving things around isn't enough) | Does digging feel good? |
| M2 | **The gremlin crew:** falling things, the look, army, first upgrades, first machine | Is the army fun? |
| M3 | More machines and jobs, zoom-out, saving | Do we want the next machine? |
| M4 | The rest of the stages, story and ending | Is it 3-6 good hours? |
| M5 | Sound, music and polish | Is it lovely? |

## 12. Decisions (product owner, 2026-11-29)

- PC, 2D, played actively, 3-6 hours with an ending, not for money.
- A public repository; the name is decided later.
- **The goal is removing 100% of a massive mountain.**
- **A gremlin army instead of plushies.** The player smashes and manages.
- Gremlins haul the loot home; no bag to empty.
- Glowing squishy blob style (judged in a test scene); colour shows the job.
- (2026-11-30) Diamonds, made by the gremlins' factory, are the one money. No prestige for now.

## 13. Open questions

1. A name for the game. "Lost & Found" is already used by other games.
2. Assumed, not yet confirmed: side view. (Money: diamonds, decided 2026-11-30.)
