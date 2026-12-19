# Spec 08 playtest: all feedback

Played 2026-12-16 to 2026-12-19 by the product owner, a fresh start, sent in pieces with screenshots and a page of
handwritten notes ("Playtest 16.12"), read back to the product owner and confirmed by them. Every point is here,
grouped by topic; the numbers in brackets are the order in which they came in.

"Cause" is what the code and the data say (read, not yet measured in a running game). Points without one are wishes,
or are not looked into yet.

**The biggest finding (16):** "The game's progress should feel like progress when I upgrade, but right now it feels
like I have to put out fires: I upgrade something, then something else becomes the bottleneck, and I just keep doing
that over and over." Most points in A and B are symptoms of it.

**What works:** the Quake fist "feels INSANE fun", because you no longer have to hit the little things one by one
(14). Depth belts made hauling better once found (2). The paved road looks better (10).

## A. Progress, the flow of junk, hauling

| # | Feedback | Cause |
|---|---|---|
| A1 (16) | **Upgrades feel like putting out fires, not progress**: every purchase only moves the bottleneck | The junk passes a chain (smash > carry > depth belts > lift > belt home > press) that is only as fast as its slowest link, so each upgrade only moves the limit to the next link. Directions offered, not decided: (A) fewer links that can block, (B) upgrades that lift the whole chain at once, (C) slack so a link is rarely the limit, (D) the payoff made visible. Decide in the next spec |
| A2 (2) | The piles at the faces get very big, while "everything is skilled that is currently possible" | **Depth belts** (Machines) had not been bought; with them "it's better". The game never points to that card (see D2). Four Hauling nodes were still open but not yet affordable, which read as "nothing left" |
| A3 (3) | Haulers to smashers still feels very imbalanced | 8 smashers and 40 haulers, later 19 and 65 plus 5 bears and 3 golems: the Hire arrow and "Your haulers can't keep up" still asked for haulers. 5 per smasher is the top of spec 08's 2-5 target |
| A4 (3) | Belts are often empty: someone has to load them, right? | Yes: only haulers carry from the heap at the face to the belt's start (`belt_face_gap` before the face). Ideas offered: a loader at the belt's start, belts reaching into the heap, things knocked straight onto the belt, stronger hauler upgrades |
| A5 (9) | All depth belts full, and the hints contradict each other | Lift stop 128/128 full, flow bar "Dig 81 > Carry 71 > Lift 38 > Belt 49 of 135 > Press 49": the lift looks like the limit (full stops make depth belts stop, #145 back-pressure). Yet the red line said "level up Belt home", the Next line "Shaft", a box "hire more haulers". Not checked yet why the limit line names the belt |
| A6 (15) | Later the depth belts are mostly empty while heaps wait at their starts ("72 waiting") and haulers push full wheelbarrows beside the belts | Not understood yet. To check in the running game: a belt start counted full sends haulers on by foot (`Belts.is_full`, #145); belts restart with gaps after a full lift stop |
| A7 (23) | A bit more speed at the beginning | - |
| A8 (17) | A hauler hit while loading its wheelbarrow loses everything and starts over | - |
| A9 (10) | The paved road is expensive (85K a level) and doesn't feel impactful, visually | Only the road strip's picture changes, with no moment. Ideas: builders lay it, haulers visibly faster, a bigger look change per level, a lower price |

## B. The fist

| # | Feedback | Cause |
|---|---|---|
| B1 (13) | "Too much lies around! Let the haulers catch up.": "I can't use my fist?" It came back again and again | `Hands.FULL_NOTE` (#146): while `CrewRules.fist_extra` (1,700) things lie beyond the crew's full piles, punches are weak (half the things, no stamina cost). In this game the piles are huge for long stretches (A5), so it feels like a ban, and it names no way out. Ideas: name the real bottleneck, show it on the stamina bar, a higher limit, or drop the rule now that stamina exists |
| B2 (18) | Stamina drains slowly and refills super fast: "there is like no downtime!" | `stamina_seconds` 8, `rest_seconds` 6. The fist is blocked by B1 far more than by stamina |
| B3 (7) | Big things are almost impossible to break once the punch is upgraded | A big thing needs `heavy_hits` 12 cracks, a punch gives `hand_cracks` 1 at every fist level (upgrades only widen the circle). `Mountain.aim` prefers a light thing in the circle unless the pointer is exactly on the big one, and a big circle nearly always has one. Ideas: fist levels add cracks, a held punch aims at the big thing, the shockwave cracks every big thing in the circle |
| B4 (12) | A steep mountain is hard to punch | The face is a straight wall: only its thin front edge is reachable, everything behind is buried, so the circle lies mostly over things the hand can't take. Ideas: the punch takes one or two deeper, tall walls crumble into a slope, the aim snaps to the edge |
| B5 (14) | The Quake fist: cheaper and earlier, maybe weaker at first. Great at the bottom where there is room, not on the cliff | `quake_fist`: era 3, after Aftershock, 140K and 270K, circle +110 / +240. The cliff: same cause as B4 |

## C. Clarity at the mountain and in the world

| # | Feedback | Cause |
|---|---|---|
| C1 (4, 8, 24, 25) | **Too much at the mountain: no clarity, hard to catch anything.** Said four times | At a belt's start: the signs ("67.6/s", "31 waiting", "The face is 1K further on") are huge and overlap each other and the depth below; the heap, raccoons, bears, golems, belt rollers and the stamina bar sit in one spot; the loose heap spreads past the face and is drawn over the mountain, so you can't tell where the mountain ends. Ideas: small signs that never overlap (or only on pointing), the heap behind the crew and only in front of the face, a clear edge for the mountain |
| C2 (1) | Right of the shaft, belt, walkway and road can't be told apart; the road behind looks like a belt or a wall | The walkway is brown planks like a belt's frame; the road and dirt (`Backdrop`) are painted from home to where the mountain first stood and never change, so they show where the mountain and pit were dug away |
| C3 (11) | "What are these? Worms?" in the ground | A puddle with the sunset in it (`tools/art/scenery.js`, ground), repeating every 480 art pixels, also deep under the earth. **Decided (PO):** remove it and make a much cooler ground texture; offer a few looks as pictures |
| C4 (19) | The sparkle of finds in the mountain needs improving | - |
| C5 (22) | Locked cards in the Crew menu differ: the bear is a black silhouette, the golem shows colour | - |

## D. Menus and the guide

| # | Feedback | Cause |
|---|---|---|
| D1 (5) | **Bug:** scrolling in the Machines menu sometimes zooms the world | Probably the list passes the wheel on at its top or bottom end, and `Main._unhandled_input` zooms. Fix: no world zoom while a menu is open, with a test |
| D2 (5) | The guide never names Depth belts | With Depth belts at level 1 ("The face is 1.9K further on", the next level affordable), the Next line said Shaft and the red line Belt home |
| D3 (6) | The Depths tab in the Crew menu (pinning raccoons to a depth) is not needed: "kinda confusing and doesn't add value" | #123. The game spreads the crew well by itself; nothing was pinned. **"Send one away" stays** (PO). Removing the tab is for the next spec; saves with pins must still load |
| D4 (20) | The skill tree's area buttons (Your fist, Crew, Base, Smashing, Hauling, ?) are kind of useless; maybe once the tree is a lot bigger | - |
| D5 (3) | The golem's Buy button (89K) was greyed out while its card said "Affordable now" | Not checked yet |

## E. Wishes

| # | Feedback |
|---|---|
| E1 (21) | Grab junk and put it into the base by hand, or closer to the base |
