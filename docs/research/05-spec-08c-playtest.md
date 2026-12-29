# Spec 08c playtest (PO, 2026-12-29)

The PO played spec 08c and gave the feedback live (partly in German, translated here). The save from the end of the
session is kept outside the repository (`Desktop/po-saves/late-spec08c.dat`).

"Cause" says what was read in the code and data; nothing was measured in a running game.

**Good:** the first minutes feel good (belts and pace later did not hold up).

## Prices, belts, pace (lane 1, [spec 08d](../specs/08d-your-own-path.md))

| # | Feedback | Cause |
|---|----------|-------|
| 1 | Tree prices jump far too much: helmets about 40, then 1.4M; "Word of mouth" 819K. "Why are there 5 trees if I can only buy in one after 120 minutes?" | A price is what the plan (`tools/timetable.txt`) says is earned before that level is bought (helmets at minute 3 and 126). Unbought levels of an earlier era cost 1.5x or 2x (`TreeRules.era_price_factors`). |
| 2 | Areas go dead: no fist upgrade for 10 minutes and about 40 to go; the next smashing upgrade 1M while hauling has 30-84K | The checks ask for *any* purchase within 2 minutes, never one per area |
| 3 | The home belts run completely empty again ("I thought you tested it?") | Open. The bot buys at once, follows the planned crew and does not use the fist |
| 4 | Short of scrap again; a smasher 20K against a hauler 2.4K (15 and 13 owned) | The "3 haulers" rule of 08c compares raccoons bought at the same time in the plan, not at the same count. A shortage not fixed by 5 hires was known |
| 5 | Belt level 2 (the motor) does not feel faster | A level raises only the top speed; the belt runs as fast as what comes needs (`Belts._fit`) |
| 6 | The belt sometimes gets insanely fast; really irritating | The rush: 4x speed for up to 8 s after a machine level or growth (`PitRules.rush_factor`) |
| 7 | Diamonds a second go down; that should not happen | Likely the spikes and gaps of the rush; not checked |
| 8 | Raccoons get bonked a bit too often | `CrewRules.bonk_chance` 0.45; the upgrades against it cost millions |
| 9 | (Already in 08b) At the start you cannot help clear the pile | The fist only throws to a belt, a lift stop, or the press from close by |

## Menus, look, sound (lane 2)

| # | Feedback | Cause |
|---|----------|-------|
| 10 | Zooming still feels a bit jumpy at times | Open: hard step or stutter |
| 11 | Stars sparkle in empty sky | Looks like a find's glints where no thing is drawn; open |
| 12 | Music is badly wanted, taking notes from the frog project (8-bit, as said after 08b) | Spec 09 still says lo-fi |

The open points of the [08b playtest](04-spec-08b-playtest.md) on menus and look also go to lane 2.

## Rules the PO set

- **You choose your path.** Example: two upgrades cost 10K each; buying one makes only that one cost 30K. "Do I wait
  for the 30K, or take the cheaper one?" The numbers are only an example.
- Getting a bit overpowered over time is fine; it should feel satisfying. If the game gets too short, add something
  cool to stretch it.
- **How to work:** building is too slow and there are piles of feedback waiting. Two lanes at once: balance here,
  quick fixes and music in a second chat.
