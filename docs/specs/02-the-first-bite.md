# 02 — The first bite

Status: **REPLACED** by [spec 03, the gremlin crew](03-the-gremlin-crew.md). Only its mountain (#13) was built.
Milestone: **M2**. Based on vision revision 2. Replaces the digging toy of spec 01.

## 1. Goal

One question: **is it fun to make the mountain disappear and to grow stronger while doing it?**
Aim: about 15-20 minutes of play.

## 2. What the player experiences

1. The start screen shows you at the foot of a solid wall of lost things that runs off the screen. Top corner:
   **"Mountain removed: 0.000000%"**.
2. **Hold the left mouse button** on a small thing: it wobbles, pops loose, flies into your bag and leaves a
   hole. Only things **within reach of your edge of the mountain** (touching open space) can be taken.
3. Big things (a suitcase, an armchair) **don't budge**: they shake and say "Too heavy".
4. The bag holds 20. When full, click **Empty** (or press Space): the things become **buttons**.
5. Spend buttons on upgrades, each visible:

| Upgrade | Levels | What changes |
|---|---|---|
| Strength | 3 | lifts heavier things; the last level lifts the armchair |
| Quick hands | 3 | things pop loose faster |
| Reach | 3 | takes several things at once (a growing circle) |
| Bag | 3 | sack, then wheelbarrow: holds more |
| Raccoon | 2 | a raccoon removes small things on its own; the second level adds another |

6. **First zoom-out:** at a set amount removed, the camera pulls back. Your dug-out hole looks small, and far
   more mountain appears, with new and bigger things in it.
7. **One treasure:** something glints a little way inside. Dig to it and it returns to Pip.
8. The spec ends at a goal: **lift the grandfather clock** that has been in view since the zoom-out. A
   celebration, then you may keep digging.

## 3. Numbers

All in data files, tuned in the playtest. Starting point: first thing removed within 2 seconds, first upgrade
within 1 minute, something new to buy every 1-2 minutes, first raccoon after about 5 minutes.

The percentage counts the **whole** mountain of the final game, so it stays tiny. To keep early progress
visible it shows more decimals while the value is small, and a second line shows the next milestone ("Zoom
out: 63%").

## 4. Acceptance criteria

- [ ] Holding the mouse on a reachable small thing removes it for good and leaves a hole
- [ ] Buried things (not touching open space) and too-heavy things cannot be removed, and say why
- [ ] The bag fills, blocks removing when full, and emptying it gives buttons
- [ ] Each upgrade can be bought when affordable and visibly changes the game
- [ ] A raccoon removes things by itself
- [ ] The percentage only goes up and matches what was removed
- [ ] The camera zooms out once and new things appear
- [ ] The treasure and the grandfather clock can be reached and celebrated
- [ ] 60 frames per second on the product owner's PC

## 5. Not in this spec

Saving, more than one zoom-out, diggers, trucks, helicopters, other plushies than Pip, story, music, final art.

## 6. Playtest questions

1. Does removing things feel good?
2. Did you notice getting stronger? Which upgrade felt best, which felt like nothing?
3. Was there a moment where you were bored or waiting?
4. Did the zoom-out make you go "wow"?
5. Is the bag a nice rhythm or an annoying stop?
