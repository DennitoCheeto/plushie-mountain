# 07 — Smooth, fair work and a friendly guide

Status: **APPROVED** (product owner, 2026-12-08; choices 1A, 2A, 3A, 4A).
Milestone: **M3**, still before the machine age. Builds on [spec 06](06-the-pit.md) (accepted by the product
owner, 2026-12-08): everything it built stays.

## 1. Goal

One question: **does the late game run smoothly, and does every raccoon I hire make a difference I can see?**

Why: the spec 06 playtest (2026-12-08) loved the massive mountain and the belts ("feels damn amazing and cool to
play"), but found these problems, most important first:

1. **Speed.** Late in the game the frame rate drops to **10-12 fps**; the fist and zooming stutter. Our own
   speed test measured 70-110 fps, so the test misses something the real game does.
2. **Hiring doesn't feel like it matters.** 11, then 32 haulers with 1 smasher and still "haulers can't keep
   up"; more haulers and bears add nothing visible; the belt can't keep up either.
3. **The crew digs too little; the fist does most of the work.** Armchairs and other big things are still very
   hard to break and block everything. Golems hop and nothing happens. The digger is useless without a free truck.
4. **Pace.** Animations and walking sometimes look too fast; sometimes 5-10 tree nodes can be bought at once.
5. **Clarity.** The tree needs zoom and a proper text box; finds need a message that says what they do, and
   the statues need a place to look at them; the belt sign is hard to read; too much screen shake; a mascot
   should explain the start and every new milestone.
6. **A bug:** underground, workers and bears walk on air (no floor is drawn under them).

What we found while reading the numbers explains 2 and 3, and probably part of 1: **the crew knocks loose
10-40 times more junk than can be carried** (the balance model shows it). The extra stays as piles at the
faces that keep growing. The haulers really can't keep up, and the next hauler goes into a pile that never
shrinks, so it looks like it does nothing. In the meantime the real limit is often the lift, the belt or the
press, and the screen doesn't say which. And every loose thing in a pile costs the computer work on every
frame.

So this spec does three things, in this order: **make it fast**, **make the work fit together** (dig only
what can be carried, show the real limit, let the crew break big things), then **make it clear** (tree,
finds, mascot, calmer screen).

## 2. What the player experiences

1. The late game runs smoothly: punching and zooming never stutter.
2. At each work face, the loose junk stays a **pile of a sensible size**. When the pile is full, smashers stop
   knocking more loose: they break big things or help carry. The haulers work the pile down, and every new
   hauler shortens it visibly.
3. A small **flow bar** under the counter shows the whole chain: dig → carry → lift → belt → press, each with a
   number per second. **The slowest link is red**, and its hint says what to buy. Then "more haulers do
   nothing" can't happen without a reason you can see.
4. Armchairs and other big things **crack and break up** after a fair number of hits from anyone; bears and
   golems break them fast. Big things that fall from high up break apart when they land.
5. Golems **stomp a crater** you can see: things fly, a slide starts, big things nearby crack.
6. Diggers keep working without a free truck: they tip their bucket onto the nearest belt or drop box.
7. A raccoon mascot, **the Foreman**, greets you at the start and comes back at every big step to explain it
   in two or three short lines (§9).
8. The tree can be zoomed and dragged, and a node's text sits in a proper box. A find that comes home shows a
   message at the top saying what it gives; the museum lists all statues.

## 3. Choices for the product owner

**Decided (product owner, 2026-12-08): 1A, 2A, 3A, 4A**, the recommended ones (⭐). The other options stay
here for the record.

### Choice 1: how do digging and carrying fit together?

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ Full piles stop digging | Each face has a pile limit (in the data, raised by upgrades). When the pile is full, smashers break big things or carry a load themselves until there is room. | Every hauler and belt upgrade shows at once: the pile shrinks, the smashers swing again. The crew always looks busy. |
| **B** Smashers carry their own loot | No more separate haulers: every raccoon digs and carries. | Simpler, but a big change; the hauler card and its upgrades go away. |
| **C** Only stronger haulers | Keep how it works, make haulers, lifts and belts much stronger. | Fastest to build, but piles still grow whenever digging is ahead. |

### Choice 2: the mascot

| | What it means |
|---|---|
| **A** ⭐ The Foreman | An old raccoon with a hard hat and a clipboard pops up at the bottom with a speech bubble: at the start, at each era, each new kind, lifts, belts and levels. Two or three lines, then he waddles off. Can be turned off. |
| **B** Text tips only | The same explanations in a box, no character. |

### Choice 3: more say over the crew (your ideas from the playtest)

| | What it means |
|---|---|
| **A** ⭐ Send away and level pins | In the Crew menu: **send away** a raccoon (frees its room, gives back half its price) and **pin** a number of a kind to a level ("4 haulers on Level 3"). Everyone not pinned is still spread by the game. |
| **B** Send away only | Room can be freed; the game still decides all levels. |
| **C** Not yet | Both wait for a later spec about worker roles. |

### Choice 4: screen shake

| | What it means |
|---|---|
| **A** ⭐ Much less, plus a slider | The crew's hits barely shake the screen; only your fist, golems, catapults and big slides do. A shake slider (off to full) in the settings. |
| **B** Only your own fist shakes | Nothing else ever shakes the screen. |

## 4. Speed first

The target: **60 frames per second on the product owner's PC in their own late game**, and **no single
stutter you notice** (no frame over 50 ms) when punching with the fist or zooming in or out.

- **Measure the real game, not only our test.** The product owner's own late save is copied (it stays off the
  repository) and played by the speed test, together with the old test setup. The new setup becomes part of
  the speed test, so it can't slip through again.
- **First suspects:** piles of loose things that never stop growing (choice 1 stops them growing), the fist
  loosening a big circle at once, and redrawing the mountain when the zoom changes. Whatever the measurement
  finds is fixed first; the notes say what it was.
- **Loose things have a hard limit.** However the game is played, the number of things lying or flying is
  bounded (in the data). Above it, the oldest lying things far from any worker are packed back into the
  ground or, at the press side, pressed at once. Nothing is lost from the counter.
- If 60 fps can't be reached without changing how something looks or plays, we say so and ask before going on.

## 5. Digging and carrying fit together

(Written for choice 1A.)

- **Pile limit per face:** a face knocks things loose until its pile reaches the limit. The pile is drawn as
  it is now; a small sign at the face says when it is full.
- **Smashers at a full face** first break big things in reach, then pick up a load and carry it like a hauler
  (a little slower) until the pile is below the limit. They never stand idle.
- **Every hire counts:** when carrying is the limit, a new hauler raises the carry number on the flow bar
  right away, and the pile at its face shrinks. When something else is the limit, the flow bar and the hint
  say so before you buy.
- **The fist is a helper, not the engine.** Late in the game the crew takes at least three quarters of what
  is removed when the player only watches; the balance check plays without the fist and still meets the ramp.
  The fist stays strong and fun for big things, slides and the start.

## 6. Big things, golems, diggers, belts

- **Big things (armchairs, suitcases, ...)** take a number of hits (in the data); every hit leaves a visible
  crack, every raccoon can hit them, the right tool or a bear does it in a few hits. When they break they fall
  apart into normal junk. A big thing that falls a long way cracks or breaks when it lands. They never block
  a face for long.
- **Golems:** a stomp makes a crater (things fly out, a slide starts), cracks big things in the circle and
  shakes the ground with a visible ring. Golem upgrades make the crater bigger. Hop with no effect is gone.
- **Diggers** without a free truck tip their bucket onto the nearest belt or drop box. Trucks make them
  faster, they are no longer required.
- **Belts earlier but slower** (your idea): a slow hand-cranked belt home in era 1, the full belt in era 2.
- **More belt upgrades:** wider belts (two lanes), a second and third belt home, and in era 3 a **junk pipe**:
  a tube straight from a deep level up to the belt home, skipping the lift. The belt's carry number is on the
  flow bar, so you see when it is the limit.

## 7. Pace

- **Speed upgrades stop making raccoons look frantic.** Walking, climbing and swinging have a top speed that
  still looks right (in the data). Upgrades past it make loads bigger or swings stronger instead, so the
  number still goes up.
- **The tree stops coming in heaps:** node prices rise with the era like hires do. The balance check gets a
  rule: late in the game, no more than about 3 things become affordable within 30 seconds of each other.
- The 3-minute rule (the next purchase is never more than about 3 minutes away) and the 10-minute bottleneck
  rule stay.

## 8. Clarity

- **The tree:** zoom with the mouse wheel and drag to move, in its own menu. A node's text sits in a box
  next to the node with a frame, a title, what it does now and next, and the price; it never covers the node.
- **Finds:** when a find comes home, a message slides in at the top: the find's picture, its name and what it
  gives ("Golden kettle: the press pays 10% more"). Click the museum (or a "Statues" tab in the You menu) to
  see every statue with what it gives. The statues in front of the museum stand in tidy rows.
- **The belt sign** is bigger and higher, above the belt's start, with a bold number.
- **The flow bar** (§2): dig, carry, lift, belt, press per second, slowest red. Click a link to open the menu
  that improves it.
- **The floor underground:** every level has a floor drawn under it (packed junk and planks); nobody walks on
  air. A scenario test checks that every worker stands on something drawn.

## 9. The Foreman

(Written for choice 2A.)

- Appears at the bottom of the screen with a speech bubble; the game keeps running. Click to read the next
  line, or close him; he never blocks a button.
- **At the start:** three short lines: punch the mountain, hire raccoons, haul it home for diamonds.
- **At each big step:** every era, every new kind, ladders, lifts, belts, the junk pipe, each new level, the
  first find, the first full pile. Each is said once (saved).
- A settings switch turns him off; the hints and the "Next" line work without him.
- Drawn in pixel art like the crew, with a few pictures (walk in, talk, point, wave off).

## 10. Crew control

(Written for choice 3A.)

- **Send away:** in the Crew menu, a "−" next to each kind. The raccoon waves, walks off the screen, its room
  is free and half its last price comes back.
- **Pins:** in the Crew menu, per level, how many of a kind are pinned there. Pinned raccoons stay on that
  level; the rest are spread by the game as now.

## 11. Saving

- Saved: the pile limits and piles, cracked big things, the Foreman's lines already said, the settings (shake,
  Foreman), the pins.
- **A spec 06 save loads** and plays on; piles bigger than the new limit are kept and worked down.
- Save, reload and compare tests as always.

## 12. Acceptance criteria

- [ ] 60 fps on the product owner's PC with their own late save, at every zoom stop; no frame over 50 ms
      when punching or zooming; the speed test plays that setup
- [ ] The number of loose things is bounded, and nothing removed is lost from the counter
- [ ] A face's pile stops growing at its limit; smashers at a full face break big things or carry
- [ ] When carrying is the limit, one more hauler visibly raises the carry number and shrinks the pile
- [ ] The flow bar shows dig, carry, lift, belt and press per second; the slowest is red and opens its menu
- [ ] With no fist at all the crew reaches the ramp; late, the crew removes at least three quarters
- [ ] Big things crack visibly and break into normal junk; nothing blocks a face for long
- [ ] A golem's stomp makes a crater, a slide and cracks big things
- [ ] A digger works without a free truck
- [ ] A slow belt in era 1; wider and more belts and the junk pipe in the tree
- [ ] Raccoons never move faster than their top speed; the balance check's new pace rule passes
- [ ] The tree zooms and drags; a node's text is in a framed box that does not cover it
- [ ] A find coming home shows a message at the top with what it gives; all statues can be viewed
- [ ] The belt sign is readable at every near zoom stop
- [ ] Screen shake follows choice 4
- [ ] The Foreman explains the start and each big step once, and can be turned off
- [ ] Underground, everyone walks on a drawn floor
- [ ] Crew control follows choice 3
- [ ] A spec 06 save loads and plays on; save, reload and compare test

## 13. What stays

Everything from specs 04-06: the big world and the pit, the shaft, levels, ladders, lifts and belts, the
pixel look, the crew kinds, vehicles, finds, eras, the menus, the hints and the "Next" line, saving and every
acceptance criterion.

## 14. Build order

The product owner playtests only at the end of the spec. PRs with something new to watch come with a clip.

1. **Speed:** the product owner's save in the speed test, find what costs, fix it, the bound on loose things.
2. **Quick fixes:** the floor underground, calmer screen shake (+ slider), the belt sign.
3. **The flow bar.**
4. **Piles and smashers:** the pile limit, smashers break and carry.
5. **Big things, golems, diggers.**
6. **Belts:** the era 1 belt, wider and more belts, the junk pipe.
7. **Balance and pace:** top speeds, tree prices, the crew without the fist, the new rules in the balance check.
8. **The tree:** zoom and the text box.
9. **Finds:** the message at the top, the statue list, tidy statues.
10. **The Foreman.**
11. **Crew control.**
12. **Old saves and the final speed check.**

## 15. Not in this spec

The machine age (assembly lines, cranes, planes), **the raccoon city** (living quarters that grow richer, the
"help them get rich" story; the next big direction, its own spec), worker roles and worker upgrades beyond
§10, the story and the bottom of the pit, new finds and kinds, recorded sounds (#26) and music, the parked wild
ideas.

## 16. Decisions (product owner, 2026-12-08)

- Spec 06 accepted.
- The focus and order of spec 07 are left to Claude: speed first, then digging and hauling, then clarity.
- **Choices (§3): 1A** full piles stop digging; **2A** the Foreman; **3A** send away and level pins; **4A** much less shake, plus a slider.

## 17. Playtest questions

1. Does the late game run smoothly now, also when punching and zooming?
2. When you hire a hauler or a bear, can you see what it changes? Is the flow bar clear?
3. Does the crew do the work now, with the fist as a helper? Do big things still get in the way?
4. Do golems and diggers feel worth buying?
5. Does the pace feel right: the raccoons' speed, and how often you can buy?
6. Did the Foreman help, or get in the way? Are the find messages and the tree clear?
