# Spec 08b playtest (PO, 2026-12-25)

The PO played spec 08b with the new title screen, gave the feedback live (in German, translated here) and
stopped at about 7 % of the mountain removed: **too bottlenecked to be worth playing on**. The save from
that moment is kept outside the repository (`Desktop/po-saves/late-spec08b.dat`).

"Cause" says what is known from the code; "open" means not checked yet. Nothing below is decided or built:
it needs a spec the PO approves first.

## Top priority: belts full, progress that speeds up

| # | Feedback | Cause |
|---|----------|-------|
| 27 | Belts on every depth should be constantly full; empty ones feel unsatisfying. Short bottlenecks are fine if the fix is affordable and obvious (e.g. a few more smashers). | open; see 20-21, 24, 28 |
| 20 | The belts are very empty (25/s on a belt with room for 1K). | Machines grow by themselves far past what arrives. Why so little arrives: open |
| 18 | Bottlenecked; the bar called the lift the limit at 43/s while Carry, Belt and Press showed less; the lift stood empty with junk on the depths. | open |
| 21 | Smashers help haul too early, though they are weak carriers. | open (the self-balancing of 08b) |
| 29 | At 7 % removed it feels super slow, like no progress. | open |
| 31 | The further you get, the more often you should buy something, big things too, without finishing fast. Now 5-15 min waits. | open: far from the balance model's waits |
| 32 | Tree prices suddenly shoot up (Drills about 500K; nothing in Crew or Fist affordable). Idea: a **much bigger tree with gently rising prices** plus a few expensive keystones. | design change |

## Hiring

| # | Feedback | Cause |
|---|----------|-------|
| 24 | **Decided by the PO:** buy one at a time again (an optional "buy 5" later). Groups of 8 leave you stuck (smashers 2M, "in 29 min"). Replaces the 2026-12 decision to hire groups from 40 raccoons. | `ShopRules.group_from_crew` 40, `group_size` 9. One smasher alone would be about 86K |
| 25 | Prices feel far too high. | `hire_era_factors` 1.0 / 14.1 / 186: the factory makes hires about 13 times dearer at once |
| 28 | 8 smashers cost over 30 times 8 haulers. A gap is fine if balance needs it, but the balance needs more work. | Each smasher costs 29.7 % more than the last, each hauler 10.25 % |
| 17 | The number after a purchase is bigger for a smasher than for a bear, so bears seem weaker. | It shows what more gets home, not strength; open whether right |
| 30 | 13 bears owned, about 4 seen: they seem to stand exactly on each other. | open |

## Helping and the fist

| # | Feedback | Cause |
|---|----------|-------|
| 4 | At the start you cannot help clear the piles ("nowhere to throw"), when help is needed most; before the first lift you should be able to help bring things home. | the fist only throws to a belt or lift stop |
| 26 | Grabbing junk later is useless: far too little, and it gets in the way of digging. | open |
| 23 | Where does junk go that the fist digs below the lowest open depth? | From the code: up onto the lowest open depth. Not shown |

## Screen and menus

| # | Feedback | Cause |
|---|----------|-------|
| 11 | **Remove the red hint** ("... is the limit ... Next: ..."): confusing, nerve-racking, and you want to find out yourself. The Dig > Carry > Lift > Belt > Press bar goes into an optional statistics menu. | It can also point to the Shaft while naming the lift |
| 9 | The diamond counter jumps to the top middle in the skill tree. | |
| 10 | "Mountain removed" goes on a big sign in the base, off the top bar. | |
| 7 | Statues menu: cut off at the bottom, covered by the "Next" box, needs a nicer layout (like the relics menu of another game of the PO's). | |
| 19 | Machines menu: the same ("Next" box on top, bottom row cut off). | |
| 8 | Close is in the middle of the top: an X in the top right; rework the menus. | |
| 5 | Skill tree: a button that shows the whole tree again. | |
| 13 | A Home button (and a key, e.g. H) back to the base. | none exists |
| 16 | Heavy hitters (bear hits) belongs with smashing, not under Crew. | |
| 22 | The belt "!" is nerve-racking, as if you did something wrong. Say calmly what is up and what will help; keep "!" for things you can act on. | The belt is at full reach (4,000); "Longer belts" is era 3. Lower belts start further right |

## Look and sound

| # | Feedback | Cause |
|---|----------|-------|
| 1 | The title screen is still a bit boring. | |
| 2, 3 | No music yet (expected); make it 8-bit, the way another game of the PO's does it. | rest of spec 09; the lo-fi test tunes were liked before |
| 12 | Square rough edges on the mountain's side, flickering as things slide; not noticed before. | open, check whether new |
| 15 | The walkway should stand out from the dirt below, with some depth. | |

## Good

| # | Feedback |
|---|----------|
| 6 | The early game is better: diamonds come sooner, upgrades more often. |

## How to work

| # | Feedback |
|---|----------|
| 14 | Plan properly before building, the way another game of the PO's was planned. |

## Still open from earlier (listed for the PO on 2026-12-25)

| From | What | State |
|------|------|-------|
| 07: C6 | The Foreman gets a **yellow** hard hat and the name Gus | approved in spec 09, not built |
| 07: C1-C5, C9 | Guided tour, Foreman quests, his lines wait until read, a book, name tags (daredevil) | spec 09, not built |
| 07: C10 | Home button (also point 13 above) | spec 09, not built |
| 07: F4, F5, #26 | Music and recorded sounds | spec 09, not built |
| 07: C7, E1-E3 | The village: decorations, more to do there, the Foreman's house | spec 10, not written |
| 06 | Living quarters that grow richer; a plot (raccoons get rich, build a city); later eras, a huge machine | wishes, no spec |
| status.md "Open points" | Black bars in windows that are not 16:9; bought helmets no longer show on the crew | small, not built |

## Causes found (replay of a copy of the save, 2026-12-25)

Watched headless for 5 game minutes (58 raccoons, about 9 % removed), with what-if runs. Spec:
[08c](../specs/08c-full-belts.md).

| Points | Cause |
|---|---|
| 14, 20, 27 | The home belts carry about 1,000 things a second, the crew brings about 120. `Belts._backed_up` asks for growth from 200 waiting (`waiting_most` / 2); one hauler's load is 195, so single deliveries grew the lanes to 10 and the lift platform by 9 steps (38 times). |
| 20 | Loading takes 61 s (`load_seconds` 37 x cart 1.66): about 20 of 25 haulers stand loading, and junk comes in lumps. With 10 s: 64 % more a second, smashers hardly carry. |
| 18 | `Flow.limit` names the furthest link with anything waiting; one load is over `belt_pile` (40) and `lift_pile` (80). So it says Lift or Belt while carrying is the limit. "Next" names the next big step, unrelated to the limit. |
| 21 | `help_from` 0.5: on average 11 of 20 smashers and 5 of 13 bears were carrying. |
| 29, 31 | Many things on sale raise the income by 0 or only the 2.5 % of a machine level. The `pays` target accepts "its own job"; in the model carrying is the limit for the whole game, and 111 of 229 purchases raise the income by under 2 %. |
| 24, 28 | 9 smashers 2.7M, 9 haulers 73K (the replay's next prices). Real game: +18 smashers +5 % income, +18 haulers +21 %, 9 golems +16 %, paved road +8 %. |
| 30 | 13 bears on 6 depths, 2-3 per depth within about 200 px (`spread` up to `SMASHER_SPREAD` 170). |
