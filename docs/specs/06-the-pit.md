# 06 — The pit, lifts and belts

Status: **DRAFT**, choices made (product owner, 2026-12-06: 1A, 2A, 3A); waiting for the merge.
Milestone: **M3**, the step before the machine age. Based on vision revision 5. Builds on
[spec 05](05-pixel-look.md): everything it built stays.

## 1. Goal

One question: **does the yard feel alive and endless, and do I always know what to do next?**

Why: the spec 05 playtest (2026-12-06) was a success ("looks like a real game and is fun"), but it found
these problems:

- **The mountain runs out.** The world holds about 48,000 things, but the counter counts against 50 million.
  The mountain was almost gone while the counter said 0.0176%.
- **Walks grow longer and longer**, so hauling is the only bottleneck.
- **Stuck at heavy things:** workers stood idle, and it was unclear how to get a bear or the drill.
- **New crew is too cheap late** (about 10 diamonds at 170 per second).
- **The tree** needs icons and clearer big unlocks.
- **The fist is hard to aim**, even upgraded: you have to hit a thing exactly.
- **The raccoon walk** could be better, and **the base** should grow upward, not only wider.

The answer to the first two is the big idea of this spec: the world becomes **a huge mountain on top of a deep
pit of junk**, and the crew **builds ladders, lifts and conveyor belts on its own** wherever it needs to go
deeper, higher or further. Walks stay short, and the yard fills with machinery that is fun to watch. This is
the first step toward the big machine of hours 2-3.

## 2. What the player experiences

```
   base                         road                         mountain
  ______                                                        /\
 |fridge|  den  press<===========belt==========[drop]          /  \
 |tower |  __    __                              |   ladder   /    \
=|______|=|__|==|__|=============================|===#======/      \======= ground
                                                 |   #  ...junk...  junk
                                            lift |   #   the pit    junk
                                                 |___#____ ... ______junk
```

1. The game starts as today: two raccoons at the foot of the mountain, the den and the press far away.
2. The junk doesn't stop at the ground. **Under the mountain lies a pit of junk** as deep as the mountain is
   tall. When the crew digs at the foot, it goes down as well as in, and the mountain above **slides into the
   hole**: bigger, louder avalanches than ever.
3. When a raccoon needs to get somewhere it can't step to, **the builders come and put up a ladder**. Raccoons
   climb ladders into the pit and up the mountain.
4. Later the builders put up **lifts**: a platform on a rope that carries loads (and bears) up out of the pit.
   And **conveyor belts**: haulers drop their load at the near end of the belt, and it rattles home to the press
   on its own. As the dig moves on, the builders move and lengthen the belts after it.
5. The base doesn't only spread sideways any more: it **grows upward** (§10).
6. A **"Next" line** under the counter always says what the next big step is and how far away it is. When
   something blocks the crew, a hint says what fixes it and where to get it (§7).
7. The fist **hits an area**: click or hold anywhere, and everything loose enough inside the circle comes off (§9).

## 3. Choices for the product owner

**Decided (product owner, 2026-12-06): 1A, 2A, 3A**, the recommended ones (⭐). The other options stay here for the record.

### Choice 1: how big is the world, and what does the counter count?

The vision's rule: the counter is honest, and 100% means empty.

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ Big and real | About **2 million** things, every one of them really in the world (about 40 times today). The counter counts against what is really there. | A good session moves the counter by a few percent, and zoomed out you can see the dent. 100% needs the machine age. |
| **B** Truly huge | **50 million**, as the counter says today. The far inside of the mountain is stored as big blocks that break into single things when the crew gets close. | The counter moves very slowly in this spec (a fraction of a percent). More work to build, and a bigger speed risk. |
| **C** Keep it small | Count against the 48,000 things we have now, plus the pit. | The counter moves fast, but it would be empty in a few hours of this spec: not massive. |

The exact number lives in the data, so it can be tuned again when the machine age arrives.

### Choice 2: when does the pit open?

| | What it means |
|---|---|
| **A** ⭐ From the start | The crew digs down from minute one. Ladders come in era 1, so the builders have something to do early. |
| **B** With the Garage (era 2) | Until then the ground at the foot is hard-packed; the pit opens with era 2, as a big moment. |

### Choice 3: how does the game help when you're unsure?

| | What it means |
|---|---|
| **A** ⭐ Both | A "Next" line always visible under the counter, **and** a hint with an arrow when the crew is blocked. |
| **B** Only when stuck | No line; hints appear only when the crew is blocked or idle. Cleaner screen, less guidance. |

## 4. The pit and the bigger mountain

- The mountain is **much taller and wider** than today, and below the ground lies the pit of junk, as deep as
  the mountain is tall. The deeper, the darker (as spec 05 already does for the mountain's inside).
- Things fall into the pit like they fall down the mountain today: what lies above a removed thing drops, and
  steep sides slide. Digging the pit is the best way to start big avalanches.
- Heavy things (suitcases, armchairs) are spread through the pit too; deeper down they are a little more common.
- The bottom of the pit is the end of the mountain ("what is at the very bottom?"). The story is not part of
  this spec.
- Far away the mountain and the pit are drawn in the far view as today, so the whole world still fits on one
  screen when zoomed all the way out.

## 5. Ladders, lifts and belts

The player **unlocks and upgrades** them in the tree. **Where** they go, the crew decides on its own: the
builders put them up where the crew needs them, and take down ones that nobody uses any more. All three are
drawn from junk (spec 05 style) and are animated.

| | What it does | Who uses it | Era | Tree upgrades (examples) |
|---|---|---|---|---|
| **Ladder** | lets raccoons climb more than one step: into the pit, out of it, up the mountain | raccoons | 1 | more ladders at once, climb faster |
| **Lift** | a platform on a rope at the edge of the pit; carries loads and workers up | haulers drop loads on it; bears ride it | 2 | more lifts, faster, bigger platform |
| **Conveyor belt** | from a drop box near the dig to the press; carries things home on its own | haulers drop loads at its end | 2 | longer belt, faster belt, a second belt, belt follows the dig to the face (era 3) |

- **Short walks:** with a belt, a hauler only walks from the dig to the drop box, not all the way home. With a
  lift, things from the pit go up on the platform instead of being carried up ladders.
- **Building them is part of the show:** builders run out with planks, put up the ladder or the belt piece by
  piece, and the belt starts rattling. The builders' existing rules apply (they are never hired, never bonked).
- **Each has a limit you can see:** a belt carries so many things per second, a lift so many per trip. If a belt
  is full, things wait at the drop box in a growing pile, so you see what to upgrade.
- Trucks and diggers keep their job: they still load at the dig and drive the road. Belts and trucks both
  bring things home.
- They are **milestone nodes** in the Haul branch (§8).

## 6. Balance: no single bottleneck

- **Hauling is no longer the only limit.** Belts and lifts make walking short; then digging, lifting, the belt
  and the press each become the limit in turn, and each has its own upgrades.
- **Hiring costs rise properly.** Late in this spec a new raccoon costs roughly **20-60 seconds of income**,
  not a few seconds. The room limit (crew of about 200) stays.
- Spec 04's rule stays: the next purchase is **never more than about 3 minutes away**.
- The balance check (a test that plays through the numbers in the data) gets two new rules: no wait over
  3 minutes, and **no single bottleneck for more than about 10 minutes in a row**.
- All numbers in the data files, tuned in the playtest. Ramp targets:

| Time | What should be happening |
|---|---|
| 5 min | the first ladder into the pit |
| 15-20 min | the Garage, the first lift and the first belt |
| 45 min | belts reach close to the dig; walks are short; digging and the belt are the limits now |
| 90 min | several belts and lifts, a crew of about 200; zoomed out, a clear dent in the mountain and pit |

## 7. Never stuck

- **Workers never stand idle.** If a smasher can't reach anything it can take (for example heavy things block
  the foot), it goes somewhere else: up a ladder, into the pit, along the face. Haulers already never idle.
- **A hint when something blocks the crew**, for example:
  - heavy things block the dig: *"Too heavy! A Bear breaks these. Crew menu → Bear (opens with the Garage)."*
  - things pile up at the dig: *"Your haulers can't keep up. Hire haulers or build a belt."*
  - the belt is full: *"The belt is full. Make it faster in the tree (Haul)."*

  The hint points with an arrow at the right button, and the card or node it means blinks when the menu opens.
  Each hint goes away once it's fixed, and doesn't nag: it comes back only if the problem comes back.
- **The "Next" line** (always visible): under the counter, for example *"Next: Garage, 1,200 ◆ (in 40 s): opens
  bears, lifts and belts"*. Clicking it opens the tree at that node.

## 8. The tree: icons and milestone nodes

- **Every node gets a pixel icon** that shows what it gives: the tool, the raccoon kind, the building, the belt.
- **Big unlocks are milestone nodes**: the eras (Garage, Factory), new kinds (Bear, Golem), vehicles, and
  ladders, lifts and belts. They are **twice as big**, have a gold frame and show a picture of what they open.
  Hovering one lists everything it opens.
- A node you can buy right now gently pulses. Locked silhouettes still show which era opens them.
- The layout and behaviour of the tree stay as they are.

## 9. The fist hits an area

- **Click or hold anywhere** on the mountain or the pit: everything that can be taken inside the circle comes
  off, nearest to the pointer first. You no longer have to hit one thing exactly.
- The circle around the pointer shows the area. Fist upgrades make the circle **bigger** and let it take
  **more things per punch**, so the upgrades feel strong.
- Heavy things inside the circle shake but stay (as now). A click on empty air does a small puff and nothing else.

## 10. Smoother walk, and a base that grows upward

**The walk:**

- The raccoon walk gets **twice as many pictures** (8 instead of 4), a little body bob and a swinging tail.
- Feet don't slide: the walking speed matches the steps at every speed upgrade.
- Short start, stop and turn-around pictures, so a raccoon doesn't flip instantly.
- New moves for the new things: climbing a ladder, riding a lift (holding the rail), dropping a load at the belt.

**The base grows upward:**

- New levels of a building go **on top** where that fits: more dens stack bathtub on bathtub, bunks stack
  higher, the fridge tower gets a fridge per level.
- Each era adds something tall: a water tower made of a boiler, a crane, a chimney stack.
- Raccoons use ladders and a small lift at the base too, so the upper floors are lived in.
- Zoomed out, you can watch the skyline of the base rise era by era.

## 11. Saving

- Saved: the whole mountain and pit, every ladder, lift and belt (and things on a belt), plus everything saved
  today.
- **A spec 05 save loads:** the crew, tree, base, vehicles, statues and diamonds stay. The mountain becomes the
  new big mountain with its pit, and what was already removed still counts on the counter.
- Save, reload and compare tests as always.

## 12. Speed

A much bigger world, belts full of things and lifts going up and down must still run at **60 frames per
second** with a crew of 200. Only what is in view is drawn, and far things are drawn in the far view. The
speed check of spec 04 is run first, with the big world (§15, step 1).

## 13. Acceptance criteria

- [ ] The world is a big mountain on top of a pit of junk; the counter counts against what is really in it
      (about 2 million things, in the data), and 100% means both are empty
- [ ] Digging at the foot goes down into the pit, and the mountain slides into the hole
- [ ] Builders put up ladders where the crew needs them, and raccoons climb them into the pit and up the mountain
- [ ] Lifts carry loads and bears up out of the pit; belts carry things from a drop box near the dig to the press
- [ ] The builders move and lengthen belts as the dig moves on, and take down ones nobody uses
- [ ] Ladders, lifts and belts are unlocked and upgraded in the tree; every upgrade can be seen
- [ ] No worker stands idle while there is something it could do; heavy things don't stop the smashers
- [ ] When the crew is blocked, a hint names the fix and points to where to buy it; the "Next" line shows the
      next big step at all times
- [ ] Every tree node has an icon; eras, new kinds, vehicles, ladders, lifts and belts are bigger milestone
      nodes that show what they open
- [ ] A click anywhere takes what can be taken inside the fist's circle; upgrades make the circle bigger
- [ ] The raccoon walk has 8 pictures, feet don't slide, and raccoons climb, ride lifts and use belts visibly
- [ ] New building levels stack upward where they fit, and each era adds something tall to the base
- [ ] The balance check passes: no wait over about 3 minutes, no single bottleneck for over about 10 minutes,
      late hires cost about 20-60 seconds of income
- [ ] A spec 05 save loads and plays on; closing and starting continues exactly where it was (save, reload and
      compare test)
- [ ] 60 frames per second on the product owner's PC with 200 workers, belts and lifts running and a slide, at
      every zoom step

## 14. What stays

Everything from specs 04 and 05: the pixel look, the crew kinds, vehicles, finds and statues, eras, the menus,
the clock, saving and every acceptance criterion. The tree keeps its five branches; ladders, lifts and belts
are added to it.

## 15. Build order

The product owner playtests only at the end of the spec. PRs with something new to watch come with a clip.

1. **The big world and speed check:** the bigger mountain and the pit in the grid, the honest counter, saving
   the big world, the far view, 60 fps. If it is out of reach, we say so before building more.
2. **Digging the pit and ladders:** the crew digs down, the mountain slides in, builders put up ladders,
   raccoons climb.
3. **Lifts.**
4. **Conveyor belts**, the drop box, and belts following the dig.
5. **Never stuck:** idle workers move on, the hints, the "Next" line.
6. **The fist hits an area.**
7. **Tree icons and milestone nodes.**
8. **Balance:** hire prices, the new limits, the bottleneck rule in the balance check.
9. **Smoother walk** and the new moves.
10. **The base grows upward.**
11. **Old saves and the final speed check.**

## 16. Not in this spec

The machine age itself (assembly lines, cranes that carry, planes), the story and what is at the bottom, new
worker kinds, new finds, recorded sounds (#26) and music, a day and night cycle, the parked wild ideas.

## 17. Decisions (product owner, 2026-12-06)

- The world becomes a huge mountain plus a pit below the ground.
- The crew builds lifts, ladders and conveyor belts **on its own** where it needs to go deeper, higher or
  further; the yard should feel alive.
- Also in this spec: never stuck, tree icons and milestone nodes, balance (rising crew cost, hauling not the
  only bottleneck), the fist hits an area, a smoother walk, a base that grows upward.
- Zoom steps are fine as they are.
- **Choices (§3): 1A** about 2 million real things, the counter counts what is really there; **2A** the pit
  is open from the start, ladders in era 1; **3A** a "Next" line always visible plus hints when the crew is blocked.

## 18. Playtest questions

1. Does the mountain feel endless now? Does the counter move in a way that feels right?
2. Is it fun to watch the crew build ladders, lifts and belts? Do you understand what each one does?
3. Were you ever stuck, or unsure what to do next? Did the hints help or annoy?
4. Which limit did you hit most: digging, hauling, the belt, the press? Did it change over time?
5. Does the fist feel strong and easy to aim now?
6. Does the walk look better? Does the base look like it is growing?
