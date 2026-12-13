# Spec 07 playtest: all feedback

Played 2026-12-13 by the product owner and a **first-time player** (about one hour). From handwritten notes,
read back to the product owner and confirmed by them. German lines are translated. One unfinished line was
dropped at the product owner's request; otherwise every point is here.

"Cause" is what the code and the balance data say today (read, not yet measured in a running game). Points
without one are wishes, or are not looked into yet.

**The biggest finding:** the first-time player bought **everything in the skill tree in about one hour**. The
balance check expects 90 minutes for that, and the vision wants 3-6 hours for the game.

## A. Work, hauling, depth

| # | Feedback | Cause |
|---|---|---|
| A1 | Still the same hauler problem: you need a lot of haulers while having only 1 smasher | At the start one smasher knocks loose about 1.4 things/s. A hauler carries 3 per trip over a road of about 5,700 px at 200 px/s: about 0.05 things/s. So **one smasher feeds roughly 30 haulers**. The pile limit (#116) hides the pile but not this ratio |
| A2 | Hauler upgrades are too slow compared to the other things | Same ratio: an upgrade of 0.05 things/s is still tiny |
| A3 | The manual attack is still far too powerful; stamina for it would balance it | - |
| A4 | Belts: extending them is weird; a different way, like levelling up and spending points | Belts are 6 nodes spread over the tree |
| A5 | Belts etc. need to be levelled separately from the skill tree: to reach all the way to the right you need far more than 2 upgrades, or the walks become super long | Belts along the levels reach 4,200 px at most; the mountain is 72,000 px wide: **about 6 %** |
| A6 | Speed for the belt: the belt is still an issue, mostly expanding it | - |
| A7 | 6 levels is the maximum, but the pile is way deeper. You can dig a big hole to the bottom, but it is useless because the lifts only reach so far | 6 levels of 12 rows are 72 of 600 rows: **12 % of the depth** |
| A8 | Golems don't have an impact; the junk golem is just chilling | Golems stay on the ground, never on a level |
| A9 | A live stats page: how much work each kind of worker did ("golems did 20,000, smashers 100,000"), so the player can see what is better and what is worse | - |

## B. Skill tree

| # | Feedback | Cause |
|---|---|---|
| B1 | Not easy to understand; needs categories and names (said twice) | The branches (`SkillNode.branch`) have no heading |
| B2 | Some items have no name; the cost should always be visible | Names and prices are hidden when zoomed out (`TreeMap.labels_shown`) |
| B3 | Explain the skill tree | The Foreman never explains it |
| B4 | Smoother | Not measured yet |
| B5 | Show it better when you unlock something new | - |
| B6 | "Build a belt" is confusing: the tips say build, but you unlock it in the skill tree and don't buy a belt | `Guide.HAULING_TEXT` |

## C. First minutes, the Foreman, finding your way

| # | Feedback | Cause |
|---|---|---|
| C1 | Guided start: highlight each element step by step and explain it | - |
| C2 | Controls should be explained better | - |
| C3 | Quests from the Foreman: "build a belt", then a highlight shows it in the tree | - |
| C4 | The Foreman sometimes disappears after a while, or when you click around in a menu | His lines move on by themselves after 9 s, and he hides while a menu is open |
| C5 | A book where you can re-read what the Foreman said | - |
| C6 | The Foreman needs a yellow hat and a name | - |
| C7 | The Foreman has his own house | - |
| C8 | "Levels" is a confusing word (the Crew menu's tab); show the total number of raccoons | "Level" also means upgrade levels |
| C9 | Who are the red raccoons? | Probably the daredevil that comes with a catapult; nothing introduces him |
| C10 | A "back to base" button | - |

## D. Hard on the eyes, or looks wrong

| # | Feedback | Cause |
|---|---|---|
| D1 | In the hiring menu the hauler card flashes all the time and tells you to buy it even when you can't | A card a hint points at flips brightness every 0.25 s (`Card.BLINK_MS`) and never checks the price; because of A1 the hint hardly ever goes |
| D2 | "Pile full" is weird, fix it | With A1 a pile is full nearly always |
| D3 | The "suitcase broke" message is useless | `Main.HEAVY_NOTE` |
| D4 | Two suns; the sky is weird because there are two pictures | The sky picture is 960 pixels wide and repeats; zoomed far out, more than one fits on the screen |
| D5 | Arms are super long: bear, raccoons, Foreman | The pictures with raised or pointing arms |
| D6 | The paved road doesn't show properly; things in general could be visually clearer | Buying "Paved road" never changes the road's picture |
| D7 | The pile at the belt should be in the background and get big | It draws a few things and "+N" |

## E. The village

| # | Feedback |
|---|---|
| E1 | More interaction with the village |
| E2 | It still needs to become a lot better, bigger and smoother |
| E3 | **Decorations!** Maybe they give bonuses |

## F. A real game around it

| # | Feedback |
|---|---|
| F1 | Title screen |
| F2 | Game menu |
| F3 | Options window |
| F4 | Music: a cozy, nice loop |
| F5 | Sound effects |
