# 00 — Product vision: Lost & Found Mountain (working title)

Status: **REVISION 3, waiting for the product owner** (spec PR): things fall, see [spec 03](03-removing-feels-great.md). The M1
playtest showed that moving things around isn't the fun part. Removing them is.
Based on: [`docs/research/01-incremental-market-research.md`](../research/01-incremental-market-research.md)

## 1. One sentence

A calm, active 2D incremental game for PC: a **MASSIVE** mountain of lost things buries the plushies' home, and
your job is to **remove 100% of it**, starting with your bare hands.

## 2. Who it is for

- The product owner and their partner. Making money is not a goal.
- Someone who wants to sit down, relax and make something enormous disappear.

## 3. Product test

After any session, the player should be able to say:

> "I took a real bite out of that mountain, I'm much stronger than before, and I want to see the next thing I
> can lift."

If a feature supports none of these three, it waits.

## 4. The loop

```
 remove things  ->  haul them away  ->  earn buttons  ->  get stronger  ->  remove bigger things, faster
```

- **Remove:** what you take is gone for good and leaves a real dent.
- **Haul:** removed things fill your bag. Emptying it is one click. Later, bigger ways of hauling take over.
- **Too heavy:** big things are visible from the start but don't budge until you are strong enough. Lifting
  something that was impossible earlier is a big moment.
- **Earn:** hauled things turn into buttons.
- **The counter:** "Mountain removed: 0.000001%". It is always visible and only goes up.

## 5. Getting stronger

Every upgrade changes something you can see or hear. No invisible "+5%".

| Stage | You remove with | New things you can lift |
|---|---|---|
| 1 | Bare hands | buttons, socks, spoons |
| 2 | Shovel and wheelbarrow | books, toys, boxes |
| 3 | A raccoon crew | chairs, suitcases |
| 4 | A digger | sofas, bathtubs |
| 5 | Trucks and conveyor belts | cars, pianos |
| 6 | Helicopters | boats, trees, a whole garden shed |
| 7 | Something gloriously absurd | whatever is at the very bottom |

The stages are a first sketch. The rule behind them: **each stage removes far more than the one before**, and the
**camera zooms out**, so the earlier stage looks tiny and the mountain shows how big it really is.

Machines and helpers add to what you do. You always have something of your own to click on.

## 6. The plushies and the lost things

The villagers are the plushies known from Stuffed: **Banane** (a deadpan banana duck), **Pip** (a round polar
bear in a scarf), **Böbö** (a big chonky bear), **BamBam** (a long, proper bear with a heart) and **Robbar** (a
small chubby seal).

- Their **lost things** are treasures buried in the mountain: something glints, you dig toward it and free it.
- The more of the mountain is gone, the more of their village appears.

## 7. Shape of the whole game

- **3-6 hours to 100%, with a real ending.**
- Something new every 10-15 minutes: a tool, a machine, a helper, a giant object or a plushie.
- **The big question:** why is there a mountain of lost things, and what is at the very bottom?

## 8. Principles

1. **Removing must feel good** before anything else is built.
2. **Chill:** no timers, no fail state, no enemies.
3. **No forced resets, no waiting walls, no required fast clicking** (holding the mouse button works).
4. **Honest percentage:** it reflects what was really removed, and reaching 100% means empty.
5. **Never lose progress:** autosave.

## 9. Look, sound and tech

- **2D, side view:** you eat into the mountain from the side, the village is next to it.
- **Art drawn in code**, nothing bought. Soft felt look, to be confirmed by the product owner.
- Every material has its own soft sound (recorded CC0 sounds or made in code).
- **Godot 4.7.2, GDScript with static typing**, Windows build. Same factory as Stuffed.
- Things fall: remove one and what rested on it tumbles into the gap. A far-away part is drawn and counted in
  larger chunks, so the mountain can be enormous.

## 10. Not in the first version

Steam release, multiplayer, controller support, progress while the game is closed, prestige, a second
mountain, translations.

## 11. Milestones

| | Milestone | Question it answers |
|---|---|---|
| M0 | Factory setup (done) | - |
| M1 | Digging toy (done; result: moving things around isn't enough) | Does digging feel good? |
| M2 | **The first bite:** hands, bag, buttons, first upgrades, first helper, first zoom-out | Is removing and growing fun? |
| M3 | Stages 3-4, plushie treasures, saving | Do we want the next machine? |
| M4 | Stages 5-7, story and ending | Is it 3-6 good hours? |
| M5 | Look, sound and polish | Is it lovely? |

## 12. Decisions (product owner, 2026-11-29)

- PC, 2D, played actively, 3-6 hours with an ending, not for money.
- A plushie village; a public repository; the name is decided later.
- **The goal is removing 100% of a massive mountain**, by hand first, then with better things.

## 13. Open questions

1. A name for the game. "Lost & Found" is already used by other games.
2. Art style: keep the felt look of the digging toy?
3. Proposed, not yet confirmed: a bag that fills and empties with one click; digging from the side.
