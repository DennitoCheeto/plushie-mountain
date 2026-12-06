# 06 — The pit, lifts and belts

Status: **APPROVED** (product owner, 2026-12-06; choices 1A, 2A, 3A, 4A, 5A; the shaft and levels added
the same day).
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
pit of junk**. The crew sinks **a shaft** at the foot and works the pit **on several levels at once**, like a
quarry: some raccoons at ground level, some below. The crew **builds ladders, lifts and conveyor belts on its
own** to connect the levels: a hauler only walks along its own level to the shaft, a lift carries the load up,
a belt carries it home. Walks stay short, and the deeper you get, the bigger the machinery grows. This is the
first step toward the big machine of hours 2-3.

## 2. What the player experiences

```
   base                     road                     shaft         mountain
  ______                                               |              /\
 |fridge|  den  press<=========belt home=============[top]           /  \
=|______|=|__|==|__|===================================#==\ level 0  /    \==== ground
                                                       #   \______/  junk
                                                  lift #===  level 1 \___  junk
                                                       #===       level 2 \___ junk
                                                       #___________ level 3 ___\ junk
```

1. The game starts as today: two raccoons at the foot of the mountain, the den and the press far away.
2. The junk doesn't stop at the ground. **Under the mountain lies a pit of junk** as deep as the mountain is
   tall. The crew **sinks a shaft** at the foot, and the builders put a ladder in it.
3. From the shaft the crew digs sideways at several depths: **levels**, open steps like in a quarry (loose junk
   can't hold a roof, so there are no covered tunnels). Each level has its own work face. **Raccoons work on
   all levels at once**: some at ground level, some below. The mountain above keeps **sliding into the
   quarry**: bigger, louder avalanches than ever.
4. A hauler walks only **along its own level to the shaft**. At first it climbs the ladder with its load; later
   the builders put up a **lift** in the shaft that carries loads (and bears) up, and a **conveyor belt** from
   the top of the shaft to the press. As levels are added, the shaft gets a lift stop per level and the
   machinery grows.
5. The base doesn't only spread sideways any more: it **grows upward** (§10).
6. A **"Next" line** under the counter always says what the next big step is and how far away it is. When
   something blocks the crew, a hint says what fixes it and where to get it (§7).
7. The fist **hits an area**: click or hold anywhere, and everything loose enough inside the circle comes off (§9).

## 3. Choices for the product owner

**Decided (product owner, 2026-12-06): 1A, 2A, 3A, 4A, 5A**, the recommended ones (⭐). The other options stay
here for the record. Choices 4 and 5 came with the shaft and levels, added after the first approval.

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

### Choice 4: how does a new level open?

| | What it means |
|---|---|
| **A** ⭐ Bought in the tree | Each new level is a big milestone node ("Level 2"): buying it feels like an upgrade. |
| **B** On its own | The crew opens the next level when the shaft is deep enough. |

### Choice 5: who decides which raccoon works on which level?

| | What it means |
|---|---|
| **A** ⭐ The game | The crew spreads out on its own, with more raccoons on the levels where the most can be taken. |
| **B** The player | You move raccoons between levels in the Crew menu. |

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

### The shaft and the levels

- **The shaft** goes straight down at the foot of the mountain, against the hard ground in front of the pit
  (which never slides). The crew digs it down; the builders put a ladder in it as it goes.
- **Levels** branch off the shaft at fixed depths (the spacing lives in the data). Level 0 is the ground,
  where the crew starts. Each new level is **bought in the tree** as a milestone node (choice 4A); the shaft
  is then dug down to it and the crew starts a work face there.
- A level is an **open step** of the quarry: the crew digs sideways from the shaft into the pit, and the level
  above it slides and is dug back too, so the quarry stays stepped. Deeper levels reach further in as the
  quarry widens.
- **The crew spreads over the levels on its own** (choice 5A): more smashers where the most can be taken,
  haulers to where loose things lie. Each level has its own drop point at the shaft.
- The mountain above keeps sliding down into the quarry: the upper levels get fresh junk all the time.
- Zoomed out, you watch the quarry go down step by step and the shaft's machinery grow.

## 5. Ladders, lifts and belts

The player **unlocks and upgrades** them in the tree. **Where** they go, the crew decides on its own: the
builders put them up where the crew needs them, and take down ones that nobody uses any more. All three are
drawn from junk (spec 05 style) and are animated.

| | What it does | Who uses it | Era | Tree upgrades (examples) |
|---|---|---|---|---|
| **Ladder** | lets raccoons climb more than one step: down the shaft, between levels, up the mountain | raccoons | 1 | more ladders at once, climb faster |
| **Lift** | a platform on a rope in the shaft, with a stop at every level; carries loads and workers up | haulers drop loads on it; bears ride it | 2 | a second lift, faster, bigger platform |
| **Conveyor belt** | from the top of the shaft to the press; carries things home on its own. Later also along a level, from its work face to the shaft | haulers drop loads at its end | 2 | longer belt, faster belt, a second belt, belts along the levels that follow the face (era 3) |

- **Short walks:** a hauler only walks along its own level to the shaft, never all the way home. Without a
  lift it climbs the ladder with its load; with a lift it drops the load on the platform. The belt takes it
  from the top of the shaft home.
- **The machine grows with the quarry:** every new level adds a lift stop and a drop point; belts along the
  levels come in era 3. Deep down, the shaft is a tower of ladders, lift stops and belts.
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
| 5 min | the shaft starts, the first ladder in it; Level 1 is the first thing to save up for |
| 15-20 min | Level 1 worked; the Garage, the lift in the shaft and the belt home |
| 45 min | three or four levels at once; walks are short; digging, the lift and the belt are the limits now |
| 90 min | many levels, belts along them, a crew of about 200; zoomed out, a deep stepped quarry and a dent in the mountain |

## 7. Never stuck

- **Workers never stand idle.** If a smasher can't reach anything it can take (for example heavy things block
  the foot), it goes somewhere else: up a ladder, into the pit, along the face. Haulers already never idle.
- **A hint when something blocks the crew**, for example:
  - heavy things block the dig: *"Too heavy! A Bear breaks these. Crew menu → Bear (opens with the Garage)."*
  - things pile up at the dig: *"Your haulers can't keep up. Hire haulers or build a belt."*
  - the work faces are crowded: *"Too many raccoons, too little room. Open Level 2 in the tree (Dig)."*
  - the belt is full: *"The belt is full. Make it faster in the tree (Haul)."*

  The hint points with an arrow at the right button, and the card or node it means blinks when the menu opens.
  Each hint goes away once it's fixed, and doesn't nag: it comes back only if the problem comes back.
- **The "Next" line** (always visible): under the counter, for example *"Next: Garage, 1,200 ◆ (in 40 s): opens
  bears, lifts and belts"*. Clicking it opens the tree at that node.

## 8. The tree: icons and milestone nodes

- **Every node gets a pixel icon** that shows what it gives: the tool, the raccoon kind, the building, the belt.
- **Big unlocks are milestone nodes**: the eras (Garage, Factory), new kinds (Bear, Golem), vehicles,
  ladders, lifts and belts, and every new level ("Level 2"). They are **twice as big**, have a gold frame and show a picture of what they open.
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

- Saved: the whole mountain and pit, the shaft and the levels, every ladder, lift and belt (and things on a
  belt or a lift), plus everything saved today.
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
- [ ] The crew sinks a shaft at the foot with a ladder in it; the mountain slides into the quarry
- [ ] Each new level is bought in the tree; the crew then digs it out as an open step from the shaft
- [ ] Raccoons work on several levels at once, spread by the game, more where the most can be taken
- [ ] A hauler walks only along its own level to the shaft, never all the way home from below
- [ ] Builders put up ladders where the crew needs them, and raccoons climb them between levels and up the mountain
- [ ] A lift in the shaft stops at every level and carries loads and bears up; a belt carries things from the
      top of the shaft to the press; in era 3 belts run along the levels
- [ ] The builders lengthen belts as the faces move on, and take down ones nobody uses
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
2. **The shaft, levels and ladders:** the crew sinks the shaft, Level 1 in the tree, digging levels as open
   steps, the crew spread over the levels, the mountain slides in, builders put up ladders, raccoons climb
   (haulers climb with their loads).
3. **Lifts** in the shaft, a stop per level.
4. **Conveyor belts:** from the shaft home, then along the levels following the faces.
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
- **The shaft and levels** (PO idea, 2026-12-06): the crew works on different levels, some underground and some
  at ground level, and the machinery grows the further you get, so the haulers' walks stay short. Levels
  are open steps (loose junk holds no roof). **4A** each level is bought in the tree; **5A** the game spreads
  the crew over the levels.

## 18. Playtest questions

1. Does the mountain feel endless now? Does the counter move in a way that feels right?
2. Is it fun to watch the crew build ladders, lifts and belts? Do you understand what each one does?
   Does working on several levels feel good, and does the machinery feel like it grows?
3. Were you ever stuck, or unsure what to do next? Did the hints help or annoy?
4. Which limit did you hit most: digging, hauling, the belt, the press? Did it change over time?
5. Does the fist feel strong and easy to aim now?
6. Does the walk look better? Does the base look like it is growing?
