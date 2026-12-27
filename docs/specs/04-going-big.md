# 04 — Going big

Status: **APPROVED** (product owner, 2026-11-30).
Milestone: **M3**. Based on vision revision 4. Builds on [spec 03](03-the-gremlin-crew.md): its last step
(#29 catapult, #30 heavy things, #31 clock) moves into this spec, see §12.

## 1. Goal

One question: **does it feel massive, and does it keep getting bigger?** Slow and small at the start, then a
ramp until a huge crew with vehicles tears into a mountain that still dwarfs it.
Aim: about **90 minutes** of play, from two gremlins and a tent to a crowd of about 200 and a factory town.

It should feel like **building a civilization from scratch**: first hands and mallets, then pickaxes, then
drills and trucks. The base visibly grows, and watching the gremlins work and build is fun in itself, like
watching an ant farm.

Why: the #28 playtest said "feels good for a very first prototype", and asked for a bigger world, zoom, separate
menus (a really cool skill tree, hiring new kinds, vehicles), diamonds from a factory instead of buttons, and a
nicer home. The upgrades are what matters most. And: **never "wait two hours for the next upgrade"**.

The "BIG massive machine" for hours 2-3 (assembly lines, cranes, planes) is the **next** spec. This one builds
the road to it.

## 2. What the player experiences

1. You start zoomed in at the foot of the mountain with **one smasher and one hauler**, as now. Home is no
   longer next to the mountain: far to the left, about three screens away, stands a **tent with a hand-cranked
   junk press**.
2. **Mouse wheel zooms**, holding the right mouse button (or A/D) **moves the view**. Zoomed all the way out you
   see the base, the long road and the **whole mountain**, and your crew is a few glowing dots at its foot.
3. The hauler walks the road with its load. At the base the trash goes into the press, it shakes and puffs,
   and **diamonds** pop out. Diamonds are the only money. Buttons are gone.
4. Three menus, opened with buttons along the bottom of the screen or keys:
   **Crew (C)**, **Skill tree (T)** and **Vehicles (V)**. The game keeps running behind them.
5. Sometimes a **find** sparkles in the mountain; you click it, and it becomes a statue at the base that the
   gremlins worship and that makes the whole crew stronger (§8).
6. You raise the base through **eras** (§3): tent, workshop, factory. Each era is built by the gremlins in
   front of you and opens new tools, kinds and vehicles.
7. The counter "Mountain removed: 0.000000%" stays. It counts what arrived **at the base**.

## 3. The base: from a tent to a factory

The base grows in **eras**. Each era is one big building in the Base branch of the tree. Buying it opens the
next tier of nodes in **every** branch, so all of the crew moves up together.

| Era | The base | Tools | Hauling | New kinds and machines |
|---|---|---|---|---|
| 1 Camp | tent, hand-cranked junk press, a campfire | little mallet, big mallet | by hand | smasher, hauler |
| 2 Workshop | wooden workshop, sorting table, bunk huts, lanterns along the road | pickaxe | carts | big gremlin |
| 3 Factory | crooked junk tower with chimney, diamond chute, a paved road | drill, jackhammer | trucks, digger | junk golem, catapult |
| 4 Machine age | **next spec**, shown only as a dark silhouette at the end of the tree | | | |

- **Gremlins build it.** When you buy a building, pink **builder gremlins** come out with planks and hammers,
  put up scaffolding and build it piece by piece. It takes 10-30 seconds; meanwhile everything else keeps
  working and you can keep buying.
- Smaller buildings come between eras: more bunk huts (room for more gremlins), a bigger press, lamps, a
  diamond heap that grows with your money.
- Idle gremlins at the base have little lives: they sit by the fire, wave, carry planks. The base should be
  worth zooming in on.
- Drawn in code in the glowing night style. The old house is gone.
- Different things can be worth different amounts (a book more than a button). Numbers in data.

## 4. Room and zoom

- The road between the base and the mountain is long, so **hauling is the early bottleneck**. That is on
  purpose: it makes carts, trucks and the haul upgrades feel strong.
- Zoom range: from today's close view to the whole mountain plus base on one screen.
- Zoomed out, the far part of the mountain is drawn **coarser** (blocks instead of single things), and far
  gremlins are drawn as simple glowing dots. Up close it looks exactly like today.
- Your fist works at any zoom; its circle scales with the view.

## 5. Crew menu (hiring)

A card per kind: picture, one line on what it does, how many you have, price of the next. Each hire costs a
bit more than the last. Locked kinds show as dark silhouettes with the era that unlocks them.

| Kind | Colour | Era | What it does |
|---|---|---|---|
| Smasher | teal | 1 | as now |
| Hauler | orange | 1 | as now |
| **Big gremlin** | purple | 2 | three times the size, slow, one hit knocks loose a whole chunk and starts slides; breaks heavy things |
| **Junk golem** | green, glowing eyes | 3 | built by the factory out of trash; stomps, and each stomp shakes loose a circle of things; never bonked |

- How many gremlins fit is shown ("Crew 12 / 20") and grows with the bunk huts, up to about **200**.
- Builders (pink) are not hired; they come with the base.
- Each kind has its own colour, so the army stays readable.

## 6. Skill tree

The heart of this spec. The product owner's reference ("Here Comes the Horde", not to be copied) felt good
because **the tree went in different directions** and **every upgrade had real impact**.

**Rules**

- The tree is a big map you drag around, with a start node in the middle and **five branches** going out.
  Buying a node lights it up and opens its neighbours.
- Each branch has a tier per era. Building the next era opens the next tier everywhere.
- You always see the next nodes with their names and prices, and further ones as dim silhouettes, so there is
  always "the next thing I can give them".
- **No small upgrades.** Every node is at least +25%, most are ×1.5 to ×2, and many add a new behaviour. The
  digging and carrying upgrades may take smaller steps, at least +8% a level, so that the game still lasts about
  three hours with full belts (PO, 2026-12-27; spec 08c §7).
  Every node changes something you can **see**: bigger tool, faster walk, a new hut at the base.
- Some nodes have levels (up to 5); each level shows.
- About **45 nodes** in this spec (around 100 purchases with levels).

**Branches** (exact nodes and numbers are in data and tuned in the playtest)

| Branch | Colour | Examples of nodes |
|---|---|---|
| **Base** | warm white | the era buildings, bunk huts (crew room), a bigger press (more diamonds per thing), faster builders |
| **Smash** | teal | the tools of each era, more things per hit, a chance for a mega hit that starts a slide |
| **Haul** | orange | faster walking, carry more, a shortcut path, haulers picking up whole piles, truck upgrades |
| **Crew** | purple | the helmets, getting up faster after a bonk, cheaper hires, big gremlin and golem upgrades |
| **You** | yellow | your fist: faster, bigger circle, a shockwave on click; more finds (§8) |

Today's shop items move into the tree (tools, helmets, fist) and into the menus (hiring, carts). The left shop
panel is removed.

## 7. Vehicles menu

Each vehicle is bought one at a time and has its own levels. Driven by gremlins, with glowing headlights.

| Vehicle | Era | What it does |
|---|---|---|
| **Carts** | 2 | as now (two levels), for every hauler |
| **Gremlin truck** | 3 | drives the road with a big load; several trucks form a convoy; levels: bigger bed, faster |
| **Gremlin catapult** (#29) | 3 | on wheels at the mountain foot; flings gremlins high up, which starts avalanches |
| **Digger** | 3 | scoops lying trash straight into waiting trucks; levels: bigger bucket |

Planes, cranes and conveyor lines come with the machine age (next spec).

## 8. Finds: statues the gremlins worship

Besides smashing with your fist, you have your own thing to collect.

- Now and then, digging uncovers a **find**: a perfectly ordinary lost thing that glows and sparkles, such as
  a single shoe, a sock, a rubber duck, a TV remote or a garden gnome. Finds glow, so you spot them even
  zoomed out.
- **Click it** and it flies home. Gremlins carry it to the base and set it up on a pedestal as a **statue**.
- Every statue is a **lasting passive upgrade**, for example the shoe: haulers walk faster, the sock: helmets
  work better, the duck: more diamonds per thing. Each one is a real step (at least +10%, many bigger), and
  they add up.
- **Gremlins worship them:** idle gremlins gather around the statues, bow, dance and bring little offerings.
  The more statues, the bigger the shrine garden at the base becomes.
- About 20 finds in this spec. Some come in pairs: finding the second shoe turns the statue into a bigger one
  with a bigger bonus.
- Never required, never a timer: if you don't click a find, a hauler brings it home later and it still
  becomes a statue. Clicking just gets it there sooner.
- The You branch makes finds show up more often.

## 9. No waiting walls

The product owner's rule: **never "now wait two hours for the next upgrade"**.

- With normal play, the next purchase is **never more than about 3 minutes away**, at any point of this spec.
- Something cheap is always buyable (one more hire, a level of an earlier node).
- A price you can't afford yet shows how long until you can ("in 40 s").
- A balance check (a unit test that plays through the numbers in the data files) proves the longest gap stays
  under that limit; changing the numbers can't quietly break it.

## 10. Ramp and numbers

All in data files, tuned in the playtest. Starting point:

| Time | What should be happening |
|---|---|
| 1 min | first diamonds arrive at the base |
| 5 min | a handful of gremlins, the first tree nodes, the first find |
| 15 min | the workshop is built (era 2), carts |
| 25 min | the first big gremlin breaks a heavy thing; the grandfather clock comes down |
| 45 min | the factory is built (era 3), the first truck, about 80 gremlins |
| 90 min | about 200 gremlins, a truck convoy, diggers, the catapult, the machine age silhouette waiting |

- Something new every 5-10 minutes; a purchase at least every 3 minutes (§9).
- Big numbers are shown short: 1.2K, 34M.
- Each era removes clearly more than the one before. The mountain must still look huge at the end.

## 11. Saving

- Autosave every 30 seconds and when the game closes; on start, the game continues where you left it.
- Saved: the mountain, loose things, diamonds, the percentage, the crew, the tree, the base, the vehicles, the
  statues.
- A "start over" button behind a confirm, in a small settings corner.

## 12. What happens to spec 03's last step

- **#29 catapult** becomes a vehicle of era 3 (§7).
- **#30 heavy things** stays; the big gremlin and the drill are what break them.
- **#31 grandfather clock** stays as the first big moment (around 25 minutes), with the crew celebrating.
- **#26 recorded sounds** stays as it is.

## 13. Sound

Generated or CC0 (listed in `docs/art/credits.md`): the press clanking, hammering builders, diamond clinks
(limited so many don't become noise), a chime for a find, truck engines, a deep thud for the big gremlin, a
stomp for the golem. No music yet.

## 14. Acceptance criteria

- [ ] The base stands far from the mountain; the mouse wheel zooms, the right mouse button or A/D moves the
      view, and zoomed all the way out the whole mountain and the base fit on screen
- [ ] Things that arrive at the base turn into diamonds; there are no buttons anywhere
- [ ] The percentage counts only what arrived at the base and only goes up
- [ ] The Crew, Skill tree and Vehicles menus open with their buttons and keys while the game keeps running
- [ ] The skill tree has five branches; buying a node opens its neighbours; locked nodes show their price
- [ ] Building an era is shown by builder gremlins putting it up, and opens the next tier in every branch
- [ ] Every node and every level visibly changes the game
- [ ] The big gremlin and the junk golem can be unlocked, hired, and do their own job
- [ ] Carts, trucks, the catapult and the digger can be bought and do their own job
- [ ] Finds sparkle and can be clicked; each becomes a statue at the base that gives its lasting bonus, and
      idle gremlins gather to worship it; an unclicked find still arrives and becomes a statue
- [ ] The balance check shows no gap longer than about 3 minutes before the next purchase
- [ ] Heavy things need the drill or a big gremlin; bringing down the grandfather clock is celebrated
- [ ] Closing and starting the game continues exactly where it was (save, reload and compare test)
- [ ] 60 frames per second on the product owner's PC with 200 gremlins, vehicles and a slide, at any zoom

## 15. Build order

Each step ends with a short playtest.

1. **Speed check:** 200 gremlins, and the coarse far-away mountain for zooming out. These are the technical
   risks; if 200 is out of reach, we say so before building more.
2. **Room and zoom:** the long road, zoom and moving the view.
3. **The camp and diamonds:** the tent and press, buttons gone.
4. **Saving.**
5. **The three menus**, with today's items moved in, and era 1 of the tree; the balance check.
6. **Building eras:** builders, the workshop and its tier.
7. **Finds** and their statues.
8. **Era 2 and 3 content:** big gremlin, heavy things (#30), the clock (#31), the factory, junk golem.
9. **Vehicles:** trucks, catapult (#29), digger.

## 16. Not in this spec

The machine age (assembly lines, cranes, planes), the earlier wild ideas (giant mallet, bomb gremlins, magnet
balloon, moon pull and so on; they may come back in the machine age), prestige, bigger mountains as levels,
story, music, progress while the game is closed.

## 17. Decisions (product owner, 2026-11-30)

- Big gremlin and junk golem are the first new kinds.
- Saving is part of this spec.
- The game keeps running while a menu is open.
- Instead of wild capstones: a civilization that grows through eras, built by the gremlins, fun to watch.
- No long waits for the next upgrade; the player can also collect things themselves.
- Finds are mundane things (a shoe and so on) that become statues: passive upgrades the gremlins worship.
- Watching the gremlins build and do things matters a lot.

## 18. Playtest questions

1. Did it feel small at the start and massive at the end? Where did the ramp feel slow or flat?
2. Did the base feel like it was growing? Did you enjoy watching the builders?
3. Which tree node felt best? Did any feel like nothing?
4. Was there ever a moment of just waiting?
5. Are the finds fun to collect? Do you like watching the gremlins worship the statues?
6. Do you zoom out? Does the mountain look huge from far away?
