# 04 — Going big

Status: **DRAFT** (waiting for product owner approval).
Milestone: **M3**. Based on vision revision 4. Builds on [spec 03](03-the-gremlin-crew.md): its last step
(#29 catapult, #30 heavy things, #31 clock) moves into this spec, see §11.

## 1. Goal

One question: **does it feel massive, and does it keep getting bigger?** Slow and small at the start, then a
ramp until a huge crew with vehicles tears into a mountain that still dwarfs it.
Aim: about **90 minutes** of play, from two gremlins to a crowd of about 200 with trucks and diggers.

Why: the #28 playtest said "feels good for a very first prototype", and asked for a bigger world, zoom, separate
menus (a really cool skill tree, hiring new kinds, vehicles), diamonds from a factory instead of buttons, and a
nicer home. The upgrades are what matters most.

The "BIG massive machine" for hours 2-3 (assembly lines, cranes, planes) is the **next** spec. This one builds
the road to it.

## 2. What the player experiences

1. You start zoomed in at the foot of the mountain with **one smasher and one hauler**, as now. The home is no
   longer next to the mountain: it is a **gremlin factory** far to the left, about three screens away.
2. **Mouse wheel zooms**, holding the right mouse button (or A/D) **moves the view**. Zoomed all the way out you
   see the factory, the long road and the **whole mountain**, and your crew is a few glowing dots at its foot.
3. The hauler walks the long road with its load. At the factory the trash goes into a hopper, the machine
   shakes and puffs, and **diamonds** pop out. Diamonds are the only money. Buttons are gone.
4. Three menus, opened with buttons along the bottom of the screen or keys:
   **Crew (C)**, **Skill tree (T)** and **Vehicles (V)**. The game keeps running behind them.
5. Early on, every purchase is a small step you can see. Later, a single node in the tree doubles something,
   a new kind of worker arrives, the first truck rolls out. The camera wants to zoom out on its own to fit
   it all; you zoom back in to enjoy the chaos.
6. The counter "Mountain removed: 0.000000%" stays. It counts what arrived **at the factory**.

## 3. The factory (the new home)

- Replaces the house. Drawn in code in the glowing night style: a crooked tower of junk with lit windows, a
  chimney, a hopper on the mountain side and a chute where diamonds tumble out into a growing heap.
- Every thing that arrives becomes diamonds right away (the counter goes up at once); the hopper animation
  and the diamonds popping out follow it, so nothing ever waits in a queue.
- The factory **grows visibly** with the Factory branch of the tree: more floors, a second chimney, a bigger
  diamond heap, lights along the road.
- Different things can be worth different amounts (a book more than a button). Numbers in data.

## 4. Room and zoom

- The road between the factory and the mountain is long, so **hauling is the early bottleneck**. That is on
  purpose: it makes carts, trucks and the haul upgrades feel strong.
- Zoom range: from today's close view to the whole mountain plus factory on one screen.
- Zoomed out, the mountain far away is drawn **coarser** (blocks instead of single things), and far gremlins
  are drawn as simple glowing dots. Up close it looks exactly like today.
- Your fist works at any zoom; its circle scales with the view.

## 5. Crew menu (hiring)

A card per kind: picture, one line on what it does, how many you have, price of the next. Each hire costs a
bit more than the last. Locked kinds show as dark silhouettes with "Unlock in the skill tree".

| Kind | Colour | What it does |
|---|---|---|
| Smasher | teal | as now |
| Hauler | orange | as now |
| **Big gremlin** | purple | three times the size, slow, one hit knocks loose a whole chunk and starts slides; breaks heavy things |
| **Junk golem** | green, glowing eyes | built by the factory out of trash; stomps, and each stomp shakes loose a circle of things; never bonked |

- How many gremlins fit is shown ("Crew 12 / 20") and grows through the Crew branch, up to about **200**.
- New kinds get their own colour, so the army stays readable.

## 6. Skill tree

The heart of this spec. The product owner's reference ("Here Comes the Horde", not to be copied) felt good
because **the tree went in different directions** and **every upgrade had real impact**.

**Rules**

- The tree is a big map you drag around, with a start node in the middle and **five branches** going out.
  Buying a node lights it up and opens its neighbours.
- You always see the next nodes with their names and prices, and further ones as dim silhouettes, so there is
  always "the next thing I can give them".
- **No small upgrades.** Every node is at least +25%, most are ×1.5 to ×2, and many add a new behaviour.
  Every node changes something you can **see**: bigger tool, faster walk, new floor on the factory.
- Some nodes have levels (up to 5); each level shows.
- About **45 nodes** in this spec (around 100 purchases with levels). Prices grow fast along a branch, so the
  player chooses a direction instead of buying everything at once.
- Each branch ends in a **wild capstone** (see §8).

**Branches** (what goes where; exact nodes and numbers are in data and tuned in the playtest)

| Branch | Colour | Examples of nodes |
|---|---|---|
| **Smash** | teal | the tools (big mallet, pickaxe, drill, then a jackhammer), more things per hit, a chance for a mega hit that starts a slide, unlocks the **big gremlin** |
| **Haul** | orange | faster walking, carry more, carts, a shortcut path, haulers picking up whole piles, unlocks **trucks** |
| **Factory** | diamond white | more diamonds per thing, bigger factory, rare **golden things** worth much more, unlocks the **junk golem** |
| **Crew** | purple | more room in the crew, the helmets, getting up faster after a bonk, cheaper hires |
| **You** | yellow | your fist: faster, bigger circle, a shockwave on click, a pull that drags loose things towards the road |

Today's shop items move into the tree (tools, helmets, fist) and into the menus (hiring, carts). The left shop
panel is removed.

## 7. Vehicles menu

Each vehicle is bought one at a time and has its own levels. Driven by gremlins, glowing headlights.

| Vehicle | What it does |
|---|---|
| **Carts** | as now (two levels), for every hauler |
| **Gremlin truck** | drives the road with a big load; several trucks form a convoy; levels: bigger bed, faster |
| **Gremlin catapult** (#29) | on wheels at the mountain foot; flings gremlins high up, which starts avalanches |
| **Digger** | scoops lying trash straight into waiting trucks; levels: bigger bucket |

Planes, cranes and conveyor lines come with the big machine (next spec).

## 8. Wild capstones (product owner picks)

One per branch, very expensive, very loud. From the ideas offered on 2026-11-29. Proposal:

| Branch | Proposal | Alternative |
|---|---|---|
| Smash | (A) **giant mallet gremlin**: one hit every few seconds that flattens a whole section | (B) bomb gremlins |
| Haul | (C) **magnet balloon**: floats over the mountain and pulls loose things up and home | (D) conveyor belt home |
| Factory | (G) **golden things**: rare things that rain diamonds when they arrive | - |
| Crew | (H) **gremlin tower**: gremlins stack into a tower to reach the very top | (E) wrecking ball made of a gremlin |
| You | (F) **moon pull**: hold to make the moon lift a whole patch of the mountain loose | - |

## 9. Ramp and numbers

All in data files, tuned in the playtest. Starting point:

| Time | What should be happening |
|---|---|
| 1 min | first diamonds arrive at the factory |
| 5 min | a handful of gremlins, the first tree nodes bought |
| 15 min | the first truck, the first branch half done |
| 25 min | the first big gremlin breaks a heavy thing |
| 45 min | about 80 gremlins, a junk golem, the catapult |
| 90 min | about 200 gremlins, several trucks and diggers, a first capstone |

- Something new every 5-10 minutes (vision says 10-15 for the whole game; the start should be faster).
- Big numbers are shown short: 1.2K, 34M.
- Each step should remove clearly more than the one before. The percentage after 90 minutes is tuned in the
  playtest; the mountain must still look huge.

## 10. Saving

A 90 minute ramp needs saving (vision principle 5, hard rule 9).

- Autosave every 30 seconds and when the game closes; on start, the game continues where you left it.
- Saved: the mountain, loose things, diamonds, the percentage, the crew, the tree, the vehicles.
- A "start over" button behind a confirm, in a small settings corner.

## 11. What happens to spec 03's last step

- **#29 catapult** becomes a vehicle (§7).
- **#30 heavy things** stays; the big gremlin and the drill are what break them.
- **#31 grandfather clock** stays as the first big moment (around 25 minutes), with the crew celebrating.
- **#26 recorded sounds** stays as it is.

## 12. Sound

Generated or CC0 (listed in `docs/art/credits.md`): factory clank and hum, diamond clinks (limited so many
don't become noise), truck engines, a deep thud for the big gremlin, a stomp for the golem. No music yet.

## 13. Acceptance criteria

- [ ] The factory stands far from the mountain; the mouse wheel zooms, the right mouse button or A/D moves the
      view, and zoomed all the way out the whole mountain and the factory fit on screen
- [ ] Things that arrive at the factory turn into diamonds; there are no buttons anywhere
- [ ] The percentage counts only what arrived at the factory and only goes up
- [ ] The Crew, Skill tree and Vehicles menus open with their buttons and keys while the game keeps running
- [ ] The skill tree has five branches; buying a node opens its neighbours; locked nodes show their next price
- [ ] Every node and every level visibly changes the game
- [ ] The big gremlin and the junk golem can be unlocked, hired, and do their own job
- [ ] Trucks, the catapult and the digger can be bought and do their own job
- [ ] The factory visibly grows with the Factory branch
- [ ] Each wild capstone the product owner picked works
- [ ] Heavy things need the drill or a big gremlin; bringing down the grandfather clock is celebrated
- [ ] Closing and starting the game continues exactly where it was (save, reload and compare test)
- [ ] 60 frames per second on the product owner's PC with 200 gremlins, vehicles and a slide, at any zoom

## 14. Build order

Each step ends with a short playtest.

1. **Speed check:** 200 gremlins, and the coarse far-away mountain for zooming out. These are the technical
   risks; if 200 is out of reach, we say so before building more.
2. **Room and zoom:** the long road, zoom and moving the view.
3. **The factory and diamonds:** the new home look, buttons gone.
4. **Saving.**
5. **The three menus**, with today's items moved in, and the first ring of the tree.
6. **The full tree**, without capstones.
7. **New kinds:** big gremlin and junk golem; heavy things (#30) and the clock (#31).
8. **Vehicles:** trucks, catapult (#29), digger.
9. **Wild capstones.**

## 15. Not in this spec

The big machine (assembly lines, cranes, planes), prestige, bigger mountains as levels, story, treasures,
music, progress while the game is closed.

## 16. Questions for the product owner

1. **Capstones (§8):** take the proposal, or swap any for the alternative?
2. **Big gremlin and junk golem (§5):** are these the right first two new kinds?
3. **Saving in this spec (§10):** OK? It is needed for 90 minutes, but it is real work.
4. **Menus keep the game running (§2):** or would you rather it pauses while a menu is open?

## 17. Playtest questions

1. Did it feel small at the start and massive at the end? Where did the ramp feel slow or flat?
2. Which tree node felt best? Did any feel like nothing?
3. Did you pick a direction in the tree, or just buy the cheapest?
4. Do you zoom out? Does the mountain look huge from far away?
5. Does the factory look good now?
