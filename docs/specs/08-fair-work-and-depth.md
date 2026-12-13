# 08 — Fair work, the whole mountain and a clear tree

Status: **choices made** (product owner, 2026-12-13: 1A, 2A, 3A, 4A, 5A if it looks good, 6A). Approved once the
product owner merges the pull request.
Milestone: **M3**, still before the machine age. Builds on [spec 07](07-smooth-and-fair.md): what §13 lists stays.
Based on the [spec 07 playtest](../research/02-spec-07-playtest.md), points A, B and D. Points C and F become
spec 09, point E spec 10 (order agreed by the product owner, 2026-12-13).

## 1. Goal

One question: **does every raccoon and every machine I buy matter, all the way to the bottom of the mountain?**

The balance model plays the game with today's numbers, without the fist. What it shows explains most of the
feedback:

| What you said | What the numbers say |
|---|---|
| "A lot of haulers for only 1 smasher" (A1, A2) | One smasher knocks loose what **27 haulers** can carry. Upgrades don't fix it: 27 at the start, 25 after 10 minutes, about 8 when the first belts come, 27 again after 45 minutes and **38** at the end. |
| "The manual attack is far too powerful" (A3) | Held down, the fist is as strong as **14 smashers** at the start and **91** after 10 minutes. |
| "Golems are just chilling" (A8) | True: when the pile on the ground is full, a golem has no room to stomp anything loose, so it stands still. Because of A1 the pile is nearly always full. |
| "You can dig to the bottom but it's useless" (A7) | The 6 levels reach 72 of 600 rows: **12 %** of the depth. |
| "Belts need far more than 2 upgrades" (A5, A6) | They reach 4,200 of 72,000 pixels: **6 %** of the width. A hole down to the bottom is already about 9,000 wide at the top. |
| Everything was bought in an hour | In the model it takes 90 minutes, and then only **25 %** of the mountain is gone. The other 75 % would take **well over 2 more hours with nothing left to buy**. |

So this spec does three things: **make the work fair** (smashers, haulers, golems, the fist), **open up the whole
mountain** (belts and depths that keep growing), and **make the tree clear and long enough**. It also repairs
what looks wrong on the screen.

## 2. What the player experiences

1. You start with one smasher and one hauler, and soon need about **three haulers per smasher**. It stays near
   that for the whole game, so both cards are always worth a look.
2. The fist is great for a burst, then it needs a breather. The crew does the work.
3. Belts, lifts and the shaft have their own place, the **Machines** menu. You level them up one by one, for
   hours, until they reach the far end and the very bottom.
4. Golems go down into the pit and bring whole walls down.
5. A **Work** page shows who really did what: "Golems 20,000, smashers 100,000".
6. The tree has named areas, every node shows its name and price, and new nodes announce themselves.
7. There is still something to buy for most of the way to 100 %.

## 3. Choices for the product owner

**Decided (product owner, 2026-12-13): 1A, 2A, 3A, 4A, 6A**, and **5A only if it really works visually**: it is
compared side by side with 5B first (§6). The other options stay here for the record. ⭐ is what Claude recommended.

### Choice 1: how do we end "30 haulers for 1 smasher"?

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ Fair numbers | Haulers get a wheelbarrow from the start and carry much more; smashers knock loose less per swing. About 3 haulers per smasher, all game long. | You still hire both kinds and see both matter. The yard looks the same, it just fits. |
| **B** One crew, one slider | You hire "a raccoon". A slider decides how many smash and how many haul, and you can move it any time. | Never the wrong hire, but the two kinds become less special. |
| **C** Teams | One card hires a team: 1 smasher with 3 haulers. | Simplest. Fewer decisions, and bigger, rarer purchases. |

### Choice 2: the fist

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ Stamina | A small bar by the pointer. About 8 seconds of full punches, then it refills in about 6. Tired, you still punch, but weakly. New tree nodes for more stamina. | Bursts at the right spot. You are never locked out. |
| **B** Just weaker | No bar; the fist simply takes fewer things. | Nothing new to learn, but less fun. |
| **C** Charged punch | Short clicks are weak; hold to charge one huge punch. | Big moments, but the old "hold and it keeps punching" is gone. |

### Choice 3: how do you level belts, lifts and the shaft?

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ Machines menu, paid with diamonds | The Vehicles menu becomes **Machines**: a card each for belts, lift, shaft, trucks and so on, with their own levels. Clicking a machine in the yard opens its card. | One money, one place. You choose: faster belts or more raccoons? |
| **B** Machines menu, paid with points | Same menu, but you earn **machine points** by removing junk (say one per 1,000 things) and spend those. | Closest to your "level up and spend points": machines never compete with hires. But it is a second money to explain, and the vision says diamonds are the only one. |

### Choice 4: how do we get to the bottom?

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ 12 depths, growing bigger | The first 6 stay as they are. Then 6 giant ones, each about 7 times as tall, down to the very bottom. | Each new depth is an event, and the crew isn't spread too thin. |
| **B** 50 small depths | Today's size, all the way down. | Many small steps. 200 raccoons over 50 depths is 4 each, and it is the hardest to keep running smoothly. |
| **C** A new shaft further right | When a spot is dug out, you build the next shaft deeper in the mountain. | Walks stay short and you "move on", but you leave your old quarry behind. The most work to build. |

### Choice 5: the shape of the tree

| | What it means |
|---|---|
| **A** ⭐ One map with named areas | The tree stays one big map. Five areas, each with its own colour and a big sign: Base, Smashing, Hauling, Crew, Your fist. |
| **B** Five tabs | One small tree per area, switched with tabs. Tidier, but you never see the whole tree. |

### Choice 6: how long should there be something to buy?

| | What it means |
|---|---|
| **A** ⭐ About 3 hours | The tree lasts about 3 hours, machine levels almost to the end. The mountain is empty after about 4-5 hours. |
| **B** About 2 hours | Faster: the mountain is empty after about 3 hours. |
| **C** Longer | The tree lasts about 4 hours, the mountain 6. More for your money, slower steps. |

## 4. Fair work

(Written for choices 1A and 2A.)

- **The target:** to carry what one smasher knocks loose takes **2 to 5 haulers**, at every point of the game. The
  balance check measures this every minute and fails outside that range. Today it never looks at it.
- **At the start**, for example: a hauler brings 12 things a trip (today 3) and a smasher knocks loose about one
  thing every two seconds (today 1.4 a second). The balance check sets the final numbers.
- **Every hauler upgrade** raises the carry number on the flow bar by at least a fifth while carrying is the limit.
- **The fist:** rested, it is worth about 10 smashers, tired about 1. From 30 minutes on the crew knocks loose at
  least three quarters, even next to a fist that is held down all the time.
- **Golems** go down the shaft (they jump, the ground shakes) to the depth with the most work. A stomp brings
  down a piece of the wall as tall as the golem and cracks every big thing in it. A full pile never stops a
  golem: it then packs the pile into bundles, which a hauler carries as one load. One golem is worth its price in
  smashers at the moment you can first buy it.
- **Full piles** still stop digging (spec 07, choice 1A), but it becomes the exception. The "PILE FULL" board goes
  (D2): the pile is simply drawn big, and the flow bar says what is missing.
- **The Work page** (A9), a tab in the Crew menu. One row per kind, your fist and every machine included: how many
  there are, how much they did in total, in the last minute, and per head. Two lists: **knocked loose** and
  **carried**. The best per head is marked.

```
  KNOCKED LOOSE     have     total    last minute   each
  Smashers            40   100,000          1,200     30
  Golems               3    20,000            400    133  << best
  Your fist            -    14,000             90      -
```

## 5. Machines for the whole mountain

(Written for choices 3A and 4A.)

- **Out of the tree, into the Machines menu:** ladders, lifts, belts, the junk pipe and the depths (18 of the
  tree's 55 nodes). The vehicles are already there.
- **Every machine is a card** with its picture, what it does now, what the next level does and the price:

| Card | What a level gives |
|---|---|
| Shaft | the next depth |
| Ladders, later the lift | more at once, faster, a bigger platform |
| Belt home | faster, wider, one more belt |
| Belts along the depths | **longer** and faster |
| Junk pipe | more a second |
| Trucks, diggers, catapults, carts | as today |

- **No early last level:** belts can be levelled until they reach the far right end of the mountain, the shaft
  until the bottom. Each level is a step you can see.
- **Belts follow the work on their own:** you buy reach, the builders extend the belt to the face (as today). When a
  belt is too short, its card and the belt's end say so ("The face is 800 further on").
- **Walks stay short:** for a player who keeps levelling, the walk from pile to belt stays under 15 seconds. The
  balance check measures it.
- **The whole depth:** 12 depths; the last one's floor is the bottom of the pit. What lies down there is a later
  spec (the ending); for now the bottom is bare ground.
- **The word "level"** only means upgrade levels from now on. The places in the pit are called **Depth 1**,
  **Depth 2** and so on, also in the Crew menu (C8).
- **Speed:** long belts and deep pits are the new load on the computer. 60 fps on the product owner's PC stays the
  target (spec 07 §4), with a mountain dug to the bottom and belts at full length in the speed test.

## 6. The tree

(Written for choices 5A and 6A.)

- **Side by side first:** before the new tree is built, the product owner gets both shapes to compare, one map with
  named areas (5A) and five tabs (5B), with the real nodes, names and prices, near and zoomed far out. The product
  owner picks. Everything below holds for both; with tabs, the area's sign becomes the tab.

- **Named areas** (B1): Base, Smashing, Hauling, Crew, Your fist, each with a colour and a sign that is readable
  at every zoom.
- **Name and price always show** (B2), at every zoom; far out, the text of neighbouring nodes never overlaps.
- **Explained** (B3): the first time you open it, the Foreman says three short lines in the tree itself: what the
  areas are, what a gold frame means, how to zoom and drag. A "?" button shows them again.
- **Something new** (B5): buying a node draws its line to the nodes it opens, and they pop up with a sound and a
  "NEW" mark until you have looked at them. The Skill tree button shows how many are new.
- **Smoother** (B4): dragging and zooming run at 60 fps. Measured first, then fixed.
- **Clear words** (B6): a hint names the place and the thing exactly as they are written there: "Machines > Belt
  home", not "build a belt".
- **Room to grow:** this is only the first part of the game (§12), and today each area has only 6 to 9 nodes.
  Many more will come, so the map is built for that from the start:
  - New nodes, whole eras and even a new area are added as data, without rebuilding the tree or the Machines menu.
  - Each area grows outwards, away from the base, era by era. Its patch grows with it and never runs into
    another area.
  - The furthest zoom stops where names and prices would start to overlap. Once the map is bigger than the screen you
    drag it; an area's sign stays in view while you are in it, and buttons with the areas' names jump to each area.
  - A test fills every area with 40 nodes and checks all of this, also at 60 fps.
- **Length:** the model's tree lasts about 3 hours, through new prices, more levels and some new nodes (stamina,
  golems, wheelbarrows). The 3-minute rule stays: the next purchase is never more than about 3 minutes away.
- **The balance check learns to punch:** it also plays with a busy fist, because real players were faster (about 60
  minutes) than the model (90).

## 7. Easier on the eyes

- **Hiring cards** (D1) never flash. A hint shows as a calm arrow on the card, and only when you can pay.
- **The "broke" message** (D3) goes. You see the thing crack and burst.
- **One sky** (D4): one sun at every zoom, and no visible edge where the picture repeats.
- **Arms** (D5) of the bear, the raccoons and the Foreman are redrawn at a normal length.
- **The road** (D6) changes with its upgrades: dirt, then gravel, then paved with a line down the middle.
- **The pile at the belt** (D7) lies behind the belt and grows into a real heap with the number waiting.

## 8. Saving

- Saved: machine levels, the depths, stamina, the Work page's totals, which new nodes were seen.
- **A spec 07 save loads** and plays on: belts, lifts and levels bought in the tree become machine levels, and
  nothing bought is lost. The Work page starts counting from then on.
- In an old save the crew and the fist will feel different, because the numbers changed. For the playtest a
  fresh start is better.
- Save, reload and compare tests as always.

## 9. Acceptance criteria

- [ ] One smasher needs 2 to 5 haulers at every minute of the balance check's play
- [ ] While carrying is the limit, a hauler upgrade raises the carry number by at least a fifth
- [ ] The fist follows choice 2; from 30 minutes on the crew does at least three quarters next to a busy fist
- [ ] Golems work at every depth, and never stand still while there is something to dig or a pile to pack
- [ ] The Work page shows total, last minute and per head for every kind, machine and the fist, and its "knocked
      loose" total matches what really came loose
- [ ] Belts, lifts and the shaft are levelled in the Machines menu and are no longer in the tree
- [ ] Belts can reach the far right end, the shaft the bottom; raccoons work there and the junk gets home
- [ ] The walk from pile to belt stays under 15 seconds for a player who keeps levelling
- [ ] Every tree node shows its name and price at every zoom without overlapping; every area has its sign
- [x] The product owner compared both tree shapes side by side and picked one before it was built (5A)
- [ ] With 40 test nodes in every area, the tree still has no overlapping text or areas, every area is one click
      away, and it runs at 60 fps
- [ ] Newly opened nodes are marked until seen; the tree explains itself once and again with "?"
- [ ] Every hint names its place and thing as written in the menu
- [ ] The balance check's tree lasts as long as choice 6 says; no wait is over 3 minutes before that
- [ ] No card flashes; no "PILE FULL" board; no "broke" message
- [ ] One sun at every zoom stop; the road changes with each road upgrade; the belt's pile is a heap behind it
- [ ] 60 fps on the product owner's PC with a pit dug to the bottom and belts at full length
- [ ] A spec 07 save loads with everything bought; save, reload and compare test

## 10. Build order

The product owner playtests only at the end of the spec, with one exception: the tree comparison (step 2), a quick
look at pictures. It comes early so that nothing waits for the answer. PRs with something new to watch come with a clip.

1. **Quick fixes** for the eyes: cards, message, sky, road, the belt's pile.
2. **The tree side by side:** both shapes as pictures for the product owner to pick from (§6).
3. **The balance check learns** the hauler ratio, the fist, the walk to the belt and the whole mountain.
4. **The Work page**, so we can see what the next steps change.
5. **Fair work:** haulers, smashers, piles.
6. **The fist's stamina.**
7. **Golems.**
8. **The Machines menu:** move belts, lifts and the shaft out of the tree; old saves.
9. **Belts to the far end.**
10. **Depths to the bottom.**
11. **The tree**, in the shape picked: areas, names and prices, "new", the explanation, smoothness.
12. **Length and prices** of the tree and the machines.
13. **Arms redrawn.**
14. **Final speed check and old saves.**

## 11. Not in this spec

- **Spec 09:** the guided start, the Foreman's quests, book, hat and name, the red raccoons, "back to base", title
  screen, game menu, options, music and sounds (C except C8, F, #26).
- **Spec 10:** the village and decorations (E, and the Foreman's house, C7).
- **Eras 4, 5, 6 and beyond**, maybe into space (§12).
- The machine age (assembly lines, cranes, planes), the story, what lies at the bottom, and the ending.

## 12. Decisions (product owner, 2026-12-13)

- The order of the next specs: 08, 09, 10.
- **Choices (§3): 1A** fair numbers; **2A** stamina; **3A** a Machines menu paid with diamonds; **4A** 12 depths;
  **6A** about 3 hours of things to buy.
- **5A** one map with named areas, **but only if it really works visually**: compare it side by side with the tabs.
  **Compared and confirmed the same day (#142): 5A.** "The visual clarity improved by miles." One condition: the tree
  must be expandable, because there are not a lot of upgrades in each area yet (§6, "Room to grow").
- **This is only the first part of the game.** Later there can be eras 4, 5 and 6, maybe going to space. The game
  should feel BIG in the future.

## 13. What stays

Everything else from specs 04-07: the big world, the crew kinds, vehicles, finds, eras, the flow bar, the
Foreman, crew control, the pixel look, the one money (unless choice 3B) and saving.

## 14. Playtest questions

1. Did you ever feel you needed far too many haulers, or far too many smashers?
2. Does the fist feel good, or does the stamina annoy you?
3. Is levelling belts and the shaft clear? Did the walks stay short?
4. Were golems worth their price? Did the Work page help you decide?
5. Could you tell what the tree's areas are and what was new?
6. When did you run out of things to buy, and how much of the mountain was gone by then?
