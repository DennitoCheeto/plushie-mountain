# 08b — Progress, not fires

Status: **choices made** (product owner, 2026-12-19: 1A, 2A, ground A). Approved once the product owner merges the pull request.
Milestone: **M3**, still before the machine age. Builds on [spec 08](08-fair-work-and-depth.md): what §12 lists stays.
Based on the [spec 08 playtest](../research/03-spec-08-playtest.md), all 25 points, starting with the biggest one
(A1). Spec 09 (a warm welcome, PR #172) comes after this one.

## 1. Goal

One question: **when I buy something, do I feel the crew get stronger?**

You said: "I upgrade something, then something else becomes the bottleneck, and I just keep doing that over and
over" (A1). The balance model plays the whole game with today's numbers, and it agrees with you:

| What the model shows | Number |
|---|---|
| Purchases that raise the income by **less than 2 %** at the moment you buy them | **275 of 367** (3 in 4) |
| Smashing and fist upgrades among them | **all of them**: mallets, pickaxe, drill, harder hits, strong fist, quake fist, ... |
| Hires among them | 36 of 39 smashers, all 35 bears, 9 of 15 golems, 71 of 108 haulers |
| How often the slowest link changes in one game | **19 to 23 times**; in the first 45 minutes it jumps between carrying and the belt home 10 times |

Why: every thing passes a chain: **knocked loose > carried to a belt > depth belt > lift > belt home > press**. The
junk can only go as fast as the slowest link. Buy anything else and nothing changes; fix the slowest and the next
one takes its place. We even built a rule into the balance check that the slowest link must change at least every
10 minutes (spec 06). That rule made the fires on purpose. It goes.

Many other points are the same problem seen from another side: huge piles while "everything is skilled" (A2), too
many haulers (A3), empty belts (A4, A6), hints that contradict each other (A5), the fist that is "not allowed" because
too much lies around (B1).

So this spec does four things: **every purchase makes the crew visibly stronger**, **the fist is always useful**,
**the mountain is easy to read**, and it fixes the smaller points and bugs.

## 2. What the player experiences

1. You buy something, and you **see it pay off**: more junk rolls home, the income goes up, and the card says by how
   much. Buying the "wrong" thing first is no longer a waste.
2. Hints speak with **one voice**: the Next line, the red line and the boxes never say different things.
3. The fist **always does something useful**. When too much lies around, you grab it and throw it home yourself.
4. At the mountain you can tell what is mountain, what is loose junk, what is belt and what is road. Signs are small
   and never overlap.
5. Big things can be cracked by an upgraded fist; a steep cliff can be punched.

## 3. Choices for the product owner

**Decided (product owner, 2026-12-19): 1A and 2A.** The other options stay here for the record. ⭐ is what Claude
recommended.

### Choice 1: how do we end the fires? (A1, the biggest point)

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ Machines keep up, the crew balances itself | Belts, the lift, the pipe and the press **always carry everything the crew brings**: when they get busy, the builders widen them on their own (one more lane, a bigger platform, a second press), and you see it happen. What you buy in the Machines menu is **reach** (the next depth, belts closer to the face, so walks get shorter) and **worth** (each thing pays more diamonds at the press). The crew already partly balances itself (smashers help carry when the piles are full); now fully: a raccoon goes where the work is, smashing or carrying, and its kind is only what it is best at. So any hire and any upgrade makes the whole crew stronger. | Every purchase helps right away. You still choose: more raccoons, better tools, more reach or more worth, but never "the one right fix". The belts stay, they just never block. |
| **B** One base | Belt home, lift, pipe and press become **one card, "The base"**. One level makes all of them stronger together, with room to spare. Smashing and carrying stay as today. | Fewer fires: only three links are left (knock loose, carry, the base). Each base level is a big step. But a fire still comes now and then. |
| **C** Keep the chain, show it honestly | The chain stays as it is. Every card shows what it would bring **right now** ("+12 a second home") or says when it would help ("helps once the lift is faster"). The flow bar warns of the next limit before it comes. | The least change. The fires stay, but they become a puzzle you can read instead of a surprise. |

**For all three** (this is the "payoff made visible" part, D in the playtest notes):
- After every purchase a small number rises from the card and from the place in the yard: "+14 a second home".
- When a limit is lifted, what was waiting behind it **rushes through**: the waiting heap empties onto the belt in a
  visible flood, and the income jumps.
- A small line in the stats shows the income over the last minutes, so you can see it climb.

### Choice 2: "Too much lies around" (B1, also E1)

Today, while about 1,700 things lie around beyond the crew's piles, the fist is weak and says "Let the haulers catch
up". You hit it again and again.

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ The hand grabs instead | The rule goes. When the piles are big, a punch at a pile **grabs a handful** and throws it onto the nearest belt or lift stop (or into the base when you are near it). Stamina is used for both. Punching the mountain stays as it is. | The fist is never "not allowed". When carrying is slow, you help carrying; this is your wish E1. |
| **B** Just drop the rule | The fist always punches at full strength; stamina is the only limit. | Simple, but with full piles your punches add to the clutter and pay nothing until the haulers catch up. |
| **C** Keep the rule, explain it | A higher limit, and the message names what to buy ("Hire haulers" or "Faster belts"). | The least change; the fist is still blocked sometimes. |

With 2A or 2B the stamina becomes the real limit, so it is retuned with the balance check (B2: today 8 seconds of
punching, 6 of rest, and it hardly ever runs out). Rested the fist stays worth about 10 smashers.

### Choice 3: the new ground (C3)

Decided already: the puddle goes. First pictures, in the game, are on the pull request (2026-12-19): **A** packed
earth with stones and roots, **B** lost things pressed into the soil (keys, a ring, a boot, a cup, a gear), **C** rock
with cracks and a few diamonds, **D** clay layers like a canyon wall. **Picked (product owner, 2026-12-19): A, packed
earth with some rocks**: "simple, some rocks, I like it". It is polished before it is built. Today the ground picture covers only the top of the earth and below it is plain dark;
the chosen look may go deeper.

## 4. Every purchase pays off

(Choice 1A.)

- **Machines never block:** a belt, lift stop or pipe that runs full grows by itself: builders come and add a lane,
  a wider platform, a faster winch. It takes a few seconds and you can watch it. Nothing waits at a machine for more
  than about a minute.
- **The Machines menu buys reach and worth:**

  | Card | What a level gives |
  |---|---|
  | Shaft | the next depth (as today) |
  | Depth belts | further into the mountain, so the walk from the face is shorter (as today) |
  | Belt home, lift, pipe | **faster**: the junk is home sooner, and haulers who ride or wait are back to work sooner |
  | Press | more diamonds for each thing (as today, and more levels) |
  | Vehicles | as today |

- **The crew balances itself:** when the piles grow, smashers carry; when the piles are empty, haulers help knock
  loose (with their bare paws, weaker than a smasher). Each kind is best at its own job and its card says so. The
  Hire menu no longer has to ask for "more haulers" all the time (A3).
- **Smashing upgrades, bears and golems help** because the time they save goes into carrying.
- **One voice for hints** (A5, D2): the Next line, the red line and the boxes all come from one place and name the
  same thing, written as in the menu ("Machines > Depth belts").
- **Belts get loaded** (A4, A6): where the face is close, the belt reaches into the heap and things knocked loose fall
  onto it. Before anything else, the empty belts beside waiting heaps (A6) are looked at in the running game and
  fixed.

## 5. The fist

- **Choice 2** (above).
- **Big things** (B3): each fist level adds a crack, and a punch with a big thing in its circle hits the big thing.
  With the top fist a big thing breaks in about 3 punches.
- **The cliff** (B4, B5): a punch reaches two things deep into a wall, and a wall much taller than its neighbours
  crumbles into a slope. The Quake fist comes earlier and cheaper (era 2), weaker at first, with levels in era 3.

## 6. Easy to read at the mountain

- **Signs** (C1): small, never over each other or over another depth. The details ("31 waiting", "The face is 1K
  further on") show when you point at the belt's end.
- **The heap** lies behind the crew and only in front of the face; the mountain gets a clear edge, so you can see
  where it ends.
- **Walkway, belt and road** (C2) look different: the walkway is a thin metal grid, belts keep their rollers. The road
  and the dirt follow what was dug away, so they never show where the mountain once stood.
- **The ground** (C3): the picture picked in choice 3, at every depth.
- **Finds** (C4) sparkle with a few clear pixel glints instead of the current shimmer.
- **Locked cards** (C5) look the same for every kind: a dark silhouette with the price.

## 7. Smaller points and bugs

- **Bug: scrolling in the Machines menu zooms the world** (D1). No world zoom while a menu is open.
- **Bug: the golem's Buy button greyed out** while its card says "Affordable now" (D5). Found and fixed.
- **The Depths tab** in the Crew menu goes (D3). "Send one away" stays. Saves with pins still load.
- **The tree's area buttons** (D4) are hidden until the tree is bigger than the screen; they come back on their own.
- **A hauler hit while loading** (A8) keeps what it had.
- **The start** (A7) is a bit faster: the first few minutes of income about a third higher.
- **The paved road** (A9) is cheaper, the builders lay it, and the haulers on it are visibly quicker.

## 8. Balance and length

- **New target:** every purchase either raises what comes home a second (or the income) by at least **2 %** within a
  minute, opens something new (a depth, room for more crew), or makes **its own job** at least 2 % better: a fist
  upgrade the fist, a helmet keeps more bonks away, cheaper hires the prices, a truck what trucks carry (product
  owner, 2026-12-22). Today 3 in 4 miss this; afterwards none may.
- **Machine levels also pay:** every level of the lift, the belts and the junk pipe makes junk pay 2.5 % more
  at the press, because the machines keep up by themselves (product owner, 2026-12-22).
- **Hiring in groups** (product owner, 2026-12-20): from 40 raccoons on, one purchase hires 9 at once.
- **The old rule goes:** "the slowest link must change every 10 minutes" (target `bottleneck`).
- **The length is about 3 hours** (product owner, 2026-12-23; before: 3.7). Now that every purchase helps,
  keeping 3.7 hours would have made the middle of the game drag. The lift comes at about 25 minutes, the factory
  at about 1 h 15, and the crew is about 60 at 90 minutes.
- The waits between purchases stay under 3 minutes.

## 9. Saving

- A spec 08 save loads and plays on: machine levels, the crew, the fist and everything bought. Pins to a depth are
  dropped quietly.
- Save, reload and compare tests as always.

## 10. Acceptance criteria

- [ ] In the balance check every purchase raises the flow home, the income or its own job by at least 2 % within a
      minute, or opens something new
- [ ] No machine holds junk back for more than about a minute; it grows by itself, and you see it
- [ ] Every purchase shows what it brought ("+14 a second home"); lifting a limit sends the waiting heap through
- [ ] The Next line, the red line and the boxes never name different things
- [x] "Let the haulers catch up" is gone; a punch at a big pile grabs a handful and throws it onto a belt (2A)
- [x] With the top fist, a big thing breaks in about 3 punches; a punch at a tall wall takes things
- [x] At a belt's start no two signs overlap, and no sign covers another depth
- [x] The heap never lies over the mountain; walkway, belt and road look different; the road follows the digging
- [x] The product owner picked the new ground from pictures (A, packed earth)
- [x] The new ground is in the game at every depth; the puddle is gone
- [x] Locked cards look alike; finds sparkle
- [ ] Scrolling a menu never zooms the world; the golem's Buy button works when the card says it can
- [ ] The Depths tab is gone and a save with pins loads
- [ ] The mountain is empty after 2.8-5 hours in the model; no wait over 3 minutes
- [ ] 60 fps on the product owner's PC, as at the end of spec 08
- [ ] A spec 08 save loads with everything kept; save, reload and compare test

## 11. Build order

The product owner playtests at the end, with one exception: the ground pictures (step 3), a quick look.

1. **Bugs and small things:** menu scroll zoom, golem button, locked cards, hauler keeps its load, Depths tab.
2. **The balance check learns** the new target ("every purchase pays off") and drops the old one.
3. ~~Ground pictures~~: done, A picked (2026-12-19).
4. **Machines keep up** (1A): they grow by themselves; levels buy reach, speed and worth.
5. **1A, step two:** the crew balances itself; one voice for hints.
6. **The payoff made visible:** numbers on purchase, the rush, the income line.
7. **The fist:** the grab (2A), stamina, big things, the cliff, Quake fist earlier.
8. **Easy to read:** signs, the heap, the mountain's edge, walkway and road, the new ground, finds.
9. **Belts get loaded** (A4, A6), the start, the road.
10. **Length and prices.**
11. **Final speed check and old saves.**

## 12. Not in this spec / what stays

- **Spec 09:** a warm welcome (guided start, Foreman quests, title screen, options, music, sounds), PR #172.
- **Spec 10:** the village and decorations.
- Eras 4, 5, 6 and the machine age.
- Everything else from specs 04-08 stays: the big world, 12 depths, the Machines menu, the tree map, stamina, golems,
  the Work page, the pixel look, the one money and saving.

## 13. Decisions (product owner, 2026-12-19)

- **1A:** machines keep up by themselves, the crew balances itself.
- **2A:** when too much lies around, the hand grabs junk instead of being weak.
- **Choice 3: A**, packed earth with stones and roots.

## 14. Playtest questions

1. When you bought something, did you feel the crew get stronger? Was there a purchase that did nothing?
2. Did you still feel you were putting out fires?
3. Was the fist ever "not allowed"? Did grabbing junk feel good?
4. Could you tell at a glance what is mountain, heap, belt and road?
5. Did the game feel too short now that every purchase helps?
