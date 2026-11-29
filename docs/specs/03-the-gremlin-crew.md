# 03 — The gremlin crew

Status: **DRAFT** (spec PR, waiting for the product owner).
Milestone: **M2**. Based on vision revision 3. Replaces [spec 02](02-the-first-bite.md) and the earlier draft
"removing feels great".

## 1. Goal

One question: **is it fun to grow a gremlin army, equip it, and watch it tear the mountain down with you?**
Aim: about 15-20 minutes of play.

Why: the mountain playtest said it looks massive, but removing is slow, static, weak in sound and not satisfying
to look at. A judge-only test scene with glowing blob gremlins was then liked very much.

## 2. The look

![Glowing blob gremlins hitting the mountain](img/gremlin-look.png)

*From the test scene (not the game). It shows the direction: night sky, moon, a dim mountain of lost things, and
glowing squishy gremlins that light their surroundings.*

- Gremlins squash, stretch, wobble and blink. Sparks, shock rings and a little screen shake on hits.
- **Colour shows the job:** teal smashes, orange hauls. Later jobs get their own colour.
- Equipment is visible on the gremlin: helmets and tools.
- The mountain stays dim, so the crew and the action stand out.

## 3. What the player experiences

1. You start at the foot of the mountain with **two gremlins: one smasher and one hauler**. Top corner:
   **"Mountain removed: 0.000000%"**. It goes up when a thing **arrives home**, so 100% means nothing is left
   lying around.
2. **Hold the left mouse button** on a thing to knock it loose yourself.
3. **Things fall:** what was above drops into the gap, and steep sides tumble towards you. A well chosen hit at
   the bottom can set off a small avalanche. There are no more holes or tunnels.
4. Gremlins walk up, leap and bonk things loose on their own.
5. **Haulers** carry the loose things home in a visible trail. What arrives home becomes **buttons**.
6. Falling things **bonk** gremlins: they fly, bounce, see stars, then get up and go again. Nobody is ever hurt
   for good, and you cannot lose.
7. Spend buttons:

| Buy | Levels | What changes |
|---|---|---|
| Hire smasher | many | one more teal gremlin |
| Hire hauler | many | one more orange gremlin; loot gets home faster |
| Helmets | 3 | bonked less often and back on their feet sooner; the helmet grows with each level |
| Tools | 3 | mallet, pickaxe, drill: faster, and can break heavier things |
| Carts | 2 | haulers carry more |
| **Gremlin catapult** (first machine) | 1 | flings gremlins high up the mountain, which starts avalanches |
| Your own fist | 3 | you knock things loose faster and in a growing circle |

8. **Heavy things** (suitcase, armchair, grandfather clock) don't budge until the tools are good enough.
9. The spec ends at a goal: **bring down the grandfather clock**. The whole crew celebrates, then you may keep
   playing.

## 4. Sound

Recorded sounds that are free to use (CC0), listed in `docs/art/credits.md`. Several variations per material.
Thuds for hits, squeaks for bonked gremlins, rumbling for avalanches. With many gremlins the sound is limited so
it never becomes noise. No music yet.

## 5. Numbers

All in data files, tuned in the playtest. Starting point: first thing knocked loose within 2 seconds, first hire
within 30 seconds, something new to buy every 1-2 minutes, catapult after about 10 minutes.

At most **40 gremlins** on screen in this spec (the test scene stayed readable up to about 30, and slowed down
beyond that).

## 6. Acceptance criteria

- [ ] Knocking a thing loose makes the things above it fall, a too steep side slides, and afterwards nothing floats
- [ ] No thing is lost or doubled by falling, and the percentage only counts things that arrived home and only
      goes up
- [ ] The game starts with one smasher and one hauler, so the first buttons arrive without buying anything
- [ ] Holding the mouse knocks things loose, including what falls under the pointer next
- [ ] A smasher knocks things loose by itself
- [ ] Haulers carry loose things home, and only arrived things give buttons
- [ ] A falling thing can bonk a gremlin, who gets up again; a helmet makes this rarer and shorter
- [ ] Every purchase can be bought when affordable and visibly changes the game
- [ ] The catapult flings gremlins up the mountain
- [ ] Heavy things need better tools, and say so
- [ ] Hits, bonks and avalanches have their own sounds
- [ ] The game has the glowing blob look, and jobs can be told apart by colour
- [ ] Bringing down the grandfather clock is celebrated
- [ ] 60 frames per second on the product owner's PC with 40 gremlins and a big avalanche

## 7. Build order

Each step ends with a short playtest.

1. Falling things, with a speed check first (moving many things at once is the technical risk).
2. The look: gremlins and mountain, one smasher and your own hits, with sound (hauling follows in step 3).
3. The army: haulers, buttons, hiring, helmets, tools.
4. The catapult, heavy things and the grandfather clock.

## 8. Not in this spec

Saving, zoom-out, more machines than the catapult, more jobs than smasher and hauler, story, treasures, music.

## 9. Playtest questions

1. Do you like watching your crew? Do you still want to hit things yourself?
2. Did you notice getting stronger? Which purchase felt best, which felt like nothing?
3. Are the bonks funny or annoying?
4. Can you still see what is going on with a big crew?
5. Was there a moment where you were bored or waiting?
