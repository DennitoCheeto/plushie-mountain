# The quarry: shaft, levels and ladders (#89, spec 06 §4, §5)

Since #148 the shaft, ladders, lifts, belts and the pipe are bought in the Machines menu, not in the tree, and
players read "Depth 1", not "Level 1": see [machines.md](machines.md). Where this note says tree node, read
machine level.

- **The shaft** is dug into the apron (the hard ground in front of the pit): its last
  `MountainRules.shaft_columns` (3) columns, from the ground down to `MountainGrid.shaft_bottom`.
  Those cells are open air (`in_shaft`, `is_open`), so the pit's first column can be dug from the
  side, and `depth` counts the shaft as air. The apron's stacks still start on the ground: things
  lying there lie on the shaft's deck. An empty column never slides (`_slide_target`): before, an
  empty apron column next to a dug-out pit column would have tried to slide nothing.
- **Levels** (`Pit`, src/pit, pure logic): level 0 is the ground, level k's floor is row
  `-k * PitRules.level_rows` (12), from depth 7 on 88 rows apart ([below](#giant-depths-150-spec-08-5)). `levels()` = 1 + `Upgrades.levels_open()` (the built `levels`
  bonus). Each level of the shaft is a building (`build_seconds`): buying it is a builder
  job, and while it runs the shaft shows dug that far (`digging`, `shaft_y`). `Main` copies
  `pit.shaft_bottom()` into the grid every frame. `level_y`, `level_at` (nearest floor),
  `level_under` (first floor at or below a y: where a loose thing lands), `left_edge` (the shaft's
  far wall, for every level below the ground).
- **Walking on a level:** a level is a flat floor like the ground: `Gremlin.floor_of(level)` =
  `level_y + walk_depth` (the lane). `Shaft` (src/pit) draws thin metal walkways (`grate`, #182) from the
  shaft's far wall to each level's face (`walkway`; `floor_drawn(level)` says where it was drawn, `test_37` checks
  everyone below stands on it), struts under them (`strut`, `strut_every()` apart), the timbered hole, the ladders
  and the headframe (`tools/art/pit.js`). Level 0 has one too, from the shaft to the face.
- **Climbing:** `Gremlin._travel(to)`: walk to the middle of the shaft, `Pit.enter` (a ladder with
  room, or NAN: wait), walk to the ladder, climb at `Pit.climb_speed()`, `Pit.leave`. While on a
  ladder `floor_y` is its y, it cannot be bonked (`is_climbing`), and it shows `Anim.CLIMB` (from
  behind, hand over hand, by the way climbed; see pixel.md "The walk"). `level` is the level it stands on (the one it left
  while climbing), `goal` where its job is. A bonk below the ground never flies past the shaft wall.
- **Smashers** aim at `floor_row()` + 0..`reach_rows`; `stand_x` uses that row's face (cached per
  grid, strength and level) and never goes past the shaft wall. Bears
  ride the lift (#90), golems jump down the shaft (#147, [crew.md](crew.md) "Golems").
- **Haulers** claim and take only what lies on their `goal` level (`Debris.claim(who, level)`,
  `take(..., level)`), climb to level 0 with the load, walk home, and go back down. Vehicles take
  from level 0 only (the default).
- **Debris:** a thrown thing lands on `pit.level_under(its y)` (`Bit.level`, its floor and left
  edge); a lying thing gets `Debris.LEVEL` from its y (`pit.level_at`), so loading needs nothing
  new. `lying_on(level)` counts; spots are per level.
- **Ladders** (`Pit.Ladder`: spot, build, share, unused, climbers): the first comes with the shaft
  and stays. `PitRules.ladder_climbers` (2) fit on one. When someone found every ladder full
  (`_waiting`) and fewer than `most_ladders()` stand, the builders put up another
  (`ladder_build_seconds`); one nobody climbed for `ladder_idle_seconds` is taken down (twice as
  fast). Tree: "More ladders" (`ladders` bonus), "Quick climbing" (`climb` factor), Haul branch.
- **Builders** go to the shaft while `pit.needs_builders()` (digging, a ladder going up or down):
  `_send_builders` treats the shaft as one more site.
- **Spreading the crew** (choice 5A): `Main.spread_crew()` every `spread_seconds`. Smashers by
  `Pit.work_at` (how many of a level's rows hold something they can take), haulers by
  `lying_on(level)` + `haul_per_smasher` per smasher sent there; `Pit.share` (largest remainder),
  `Pit.moves` moves at most `spread_moves` at a time, the last hired first (the first smasher and
  hauler stay where they are). The first spread waits `spread_seconds` after loading.
- **Saving:** the levels are machine levels ([machines.md](machines.md)); `"ladders"` (`Pit.to_save`), `"smasher_levels"`
  and `"hauler_levels"` ([level, goal] each). A raccoon saved on a ladder starts its climb again
  from the level it left.
- Clip: `tools/clip.gd ... with=big_mallet,level_1,level_2 smashers=8 haulers=8 home=-900
  follow=shaft look=900,1150 crop=1920x1080 zoom=2`.

# The lift (#90, spec 06 §5)

- **`Lifts`** (src/pit/lifts.gd, pure logic) holds every `Lift` (src/pit/lift.gd), the piles at the
  stops and who rides. `Main` owns it next to `Pit` (it looks at the pit; the pit does not know it, so
  there is no reference cycle) and sets `Gremlin.lifts`. Tree: "The lift" (`lifts` bonus: 1, then a
  second), "Fast winch" (`lift_speed` factor), "Bigger platform" (`lift_load` bonus), Haul branch,
  era 2, after More ladders. Numbers in `pit_rules.tres` ("Lifts").
- **Where:** each lift hangs in its own well `lift_width` (160) wide left of the ladder shaft, lift 0
  right next to it (`left(spot)`, `middle(spot)`). Loads wait and riders get on at `drop_x()`, on the
  landing just inside the ladder shaft, so nobody walks into a well.
- **Building:** once there is a shaft, the builders put up the lifts the tree allows
  (`lift_build_seconds`); a lift then stops at every open level (`stops`), and the builders add a stop
  for each new level (`stop_build_seconds`). `lifts.needs_builders()` sends them over like the shaft.
- **A trip:** `at` is where the platform is, in levels (float), `target` its stop. At a stop it waits
  `lift_stop_seconds` and `_swap`s: at the top it tips its load out (`take_unloaded`, [thing, spot]),
  riders get off/on (`lift_riders`, 1), it loads up to `load_limit()` from that level's pile. Then
  `_next_stop`: riders' level; with a load, more here or the top; a waiting rider; the biggest pile no
  other lift goes for.
- **Haulers** below with a lift at their `goal` walk to `drop_x()` and `lifts.drop` their load (no
  climbing). `Shaft` holds the dropped things as its children and draws `PILE_SHOWN` per pile, "+N"
  for the rest, the load on the platform and the "3/8" sign. `Shaft._tip_out` throws what came up
  onto the ground left of the well (`Bonks.SPENT`: it never bonks), for the ground's haulers.
- **Bears** (`BigGremlin._travel`) ride: walk to `drop_x()`, `call_lift`, follow the platform while
  `lift_of` is theirs, `got_off` gives the level. `Foreman` sends bears only to levels a lift reaches
  (and the ground) and counts them like smashers for the haulers.
- **Saving:** `"lifts"` (`Lifts.to_save`: each lift and its load as thing ids, the piles) and
  `"big_levels"`. Riders are not saved; a bear starts again from the level it got on at.
- Art: `lift` (the pallet platform, floor row 26) and `liftframe` in `tools/art/pit.js`. Clip:
  `tools/clip.gd ... with=big_mallet,level_1,level_2,workshop,ladders,lift smashers=8 haulers=10
  bears=2 home=-900 follow=shaft look=500,1150 crop=1920x1080 zoom=3` (a lift in `with` stands at once).
- `main.gd` must stay under the 1000-line lint limit (918 after #92 moved the save code into `GameSave`).

# Conveyor belts (#91, spec 06 §5)

- **`Belts`** (src/pit/belts.gd, pure logic) holds every `Belt` (src/pit/belt.gd); `Main` owns it next to
  `Lifts`, sets `Gremlin.belts` and `Shaft.belts`; `Conveyors` (src/pit/conveyors.gd) draws them and
  holds the things on them as its children. Numbers in `pit_rules.tres` ("Belts"). Tree (Haul branch):
  "Conveyor belt" (`belts` bonus: 1, then a second, era 2, after The lift), "Faster belts"
  (`belt_speed` factor), "Belts along the levels" (`level_belts` bonus, era 3), "Longer belts"
  (`belt_reach` bonus, pixels).
- **A belt** carries to the left: things go on at `right`, come off at `left`. Each lane is a `BeltLane` (#149,
  "Belts to the far end" below); `Belt.advance` moves them, lets the first off if it can unload, closes the
  rest up never nearer than `belt_gap`, and puts the next of its pile on once there is room. So a belt
  carries at most `speed() / belt_gap` things a second (`per_second`, "Signs" below); the rest waits in the pile at its
  start, a heap behind the belt
  (#141: `heap_shown` of them in `heap_places`, in batches filled again only when the count changes; each
  place keeps its shape, so the heap does not flicker while the belt takes from it).
- **Signs (`BeltSigns`, #182, child `Conveyors.signs`):** one small board per start (`signed_belts`): `<`, or a red `!`
  when the belt is too short. Pointing at the start (`pointer`, set by `Main._follow_view`) opens one details board:
  the rate, "N waiting", "The face is X further on". Only one is ever open and it stays under the walkway above
  (`ceiling`), so no board overlaps another or covers another depth (`test_62`). The pipe's board works the same.
  From the far stops (an art pixel under `NEAR` screen pixels) there are none. "It grew" boards still rise unasked.
- **Home belts** start at `home_x()` (left of both lift wells, with room for the pile) and end at
  `press_x` (`crew.home_x + Camp.PRESS_X`). The builders lay them towards the press at `belt_lay_speed`
  (site: the moving end); they run once there. Both share `home_pile`. What comes off at the press
  (`take_arrived`) is tipped in by `Conveyors` once a second (`delivered`, like a hauler's load).
  The lift's tip-out goes onto `home_pile` while a home belt runs (`Shaft._tip_out`).
- **Haulers** (`Hauler._leave_load`): carrying, they leave the load at the nearest running belt on their
  level (`Belts.nearest`) when its start is nearer than where they would go anyway (home on the ground,
  the lift stop below). Every frame a hauler carries, it calls `belts.note(goal)`.
- **Belts along a level** (era 3): one per level where haulers carried (`note`) and the face is
  `belt_min_length` past the shaft (on the ground the walk over the lift wells is not worth one). Left end
  at the lift stop (below; it unloads onto the lift pile) or at `home_x()` (ground; onto `home_pile`); it
  only unloads while that outlet runs, else it stops and closes up. It runs once `belt_min_length` long,
  reaches to `belt_face_gap` before the face but at most `reach()`; the builders lengthen it (`extending`)
  once the face is `belt_extend_at` further. Unused for `belt_idle_seconds` and empty: taken down at
  twice the speed; used again: put up again. Builders for a belt below work at the shaft.
- **Saving:** `"belts"` (`Belts.to_save`: each belt, its things as ids with where they lie, its pile, and
  the home pile). Old saves have none.
- Art: `belt` (band, slides along by `_run`), `beltframe`, `beltdrum` (two pictures, spins) in
  `tools/art/pit.js`; legs are the `post` tile. Clip: `tools/clip.gd ... with=big_mallet,level_1,workshop,
  ladders,lift,belt smashers=4 haulers=6 pile=60 home=-1500 follow=shaft look=-200,1100 crop=1920x1080
  zoom=4` (a belt in `with` stands at once).

# Belts earlier, wider, more, and the junk pipe (#118, spec 07 §6)

- **Era 1, the hand-cranked belt** (`crank_belt` node and bonus, needs Ladders, 400): one belt home, laid
  like any home belt, at `belt_crank_factor` (0.6 since #145) of the speed: 10.7 things a second. `Belts.has_motor`
  is false until the Conveyor belt; `Conveyors._draw_crank` turns a crank (`beltcrank`, 4 pictures) on its
  start drum.
- **Era 2, the Conveyor belt** (`belt`, `belts` bonus 1/2/3) is now the motor (full speed), then a second
  and a third belt home (`belt_spots` 3, `Conveyors.RAISE` 16/72/128). It needs the crank belt; a save from
  before #118 that has the belt counts the crank belt as bought (`Machines.load_old`). `Belts.most()` = the `belts` bonus, at least 1 with the crank.
- **Wider belts** (`wide_belts`, `belt_lanes` bonus, era 2): `Belts.lanes()` = 2. Every thing on a belt has
  a `Belt.lane`; `Belt.advance(..., lanes)` keeps the gap per lane and puts one thing into each lane with
  room, so `per_second()` (the sign) doubles. The second lane is drawn `LANE_RISE` art pixels behind, on its
  own band.
- **The junk pipe** (`junk_pipe`, `pipe` bonus: 25/40/150 things a second, era 3, after Belts along the
  levels): a glass tube from the deepest level a lift stops at (`pipe_level`) sideways into the shaft, up
  its side, over the lift frames (`pipe_rise`) and down over the home belts' pile (`pipe_path(level)`; every
  level above has a short intake). While a home belt runs it sucks `pipe_rate` a second, each from the lift
  stop where most wait (`_fullest_stop`), so it carries past the lifts from every level. Things shoot up at
  `pipe_speed` (`streams`: one `BeltLane` per stop since #150, all in it move as one), drawn in front of the tube; at the mouth they join
  `home_pile` (`pumped` counts them; the flow bar's Lift link counts them with the lifts). Its sign
  (`BeltSigns.pipe_sign`) shows when you point at its top. Art: `pipe`, `pipeside` in `tools/art/pit.js`.
- **Flow bar:** the Belt link reads "Belt 8/s of 24": what all running home belts can carry
  (`home_per_second`).
- **Saving:** each belt's entry has an 11th value, the lane of each thing (10 in older saves: all in lane
  0); `"pipe"`, `"pipe_at"`, `"pipe_from"` hold what is in the pipe. Covered by `test_belts_more`, `test_11`.
- **Balance:** the model now counts smashers whose digging is not needed as carriers (#116, at
  `smasher_carry_pace`): late, hauling grows to ~180/s with the crew full instead of ~105/s, so stronger
  belts do not leave hauling the single limit for an hour. The pipe adds to the lift stage. Retuned: crank
  belt 400, workshop 900, lift 1000, More ladders' 2nd level 2500 (after the lift, which must beat the
  ladders), Level 5 35000, Belts along the levels 27000, era 3 hires x3.5. Result: crank belt at 12 min,
  belt 15, lift 18, 4 levels at 45, everything bought at 92 min, longest single limit 9.5 min, longest wait
  139 s.
- Clip: `tools/clip.gd ... with=big_mallet,level_1,level_2,level_3,workshop,factory,ladders,lift,belt,
  wide_belts,level_belts,junk_pipe smashers=8 haulers=12 pile=60 home=-1500 follow=shaft look=-150,1150
  crop=1920x1080 zoom=2`.

# Balance and pace (#119, spec 07 §5, §7)

- Top speeds, era prices and the two new rules: [crew.md](crew.md) "Top speeds", [menus.md](menus.md)
  "Era prices" and "Pace rules".
- **What was tuned:** era 2 nodes were spread out (they came in a heap of 10 when the belt motor lifted the
  income from 17.5 to 50 a second): Bunk huts 800/2600/5000/8000/11000, Quick builders 1200/4000, Posters
  1700/4500, Sharp eyes 2200/6500, Lamp helmets 1900, Giant fist 2400/7000, Pickaxe 1500, Pile pickers
  2000/5500, Sorting table 2800, Chunk hits 3000/7500, Heavy hitters 3500/9000, Aftershock 7500, Lanterns
  700/4000, Faster belts 1800/4500/24000, Bigger platform 2500/8000/75000, 3rd belt 40000, Fast winch 3rd
  34000. Era 3: the drill 18000 (the crew's share at 45 minutes), More flats 3rd/4th 40000/55000, Bigger
  stomps 45000, Jackhammers 55000, Long belts 2nd 45000, Paved road 2nd 50000. The lift platform holds 64
  (was 40): ladder climbers carry the bigger loads too, and the lift must still beat them.
- **Result:** Level 1 at 5 min, crank belt 12, belt and lift 15-16, 4 levels at 28, factory 37, everything
  bought at 90 min; longest wait 140 s, longest single limit 9.7 min (hauling, early era 3), at most 3 cheap
  tree nodes from the workshop on; the crew's share next to a busy fist 78 % at 45 min, 88 % at 60.

# Targets and the whole mountain (#143, spec 08 §4-§6)

- **Targets:** `data/balance_targets.tres` (`BalanceTargets`, src/shop) holds what a whole play must keep to,
  each with a switch (`..._on`). `test_balance_targets` plays the model twice to 100 %, without the fist and
  with a busy one (`Balance.busy_fist`), prints every purchase and every minute, and fails when a target
  that is **on** is missed, or one that is **off** is met by both plays (then switch it on, so it stays met).

  | Target | Wanted | Today (no fist) | Reached by |
  |---|---|---|---|
  | `haulers` **on** | 2-5 per smasher, every minute in which `walk` is met (now every one) | met | #145, #149 |
| `step` off | while hauling is the limit, a hauler upgrade carries at least 1.2 times as much | the cart x1.17 next to a busy fist | #145, open |
  | `wait` **on** | next purchase within 3 min | 106 s at most | #145 |
  | `crew` **on** | at least 75 % next to a fist held down all the time, from 30 min | 94 % at 30 min | #146 |
  | `fist` **on** | rested worth 5-16 smashers, tired 0.4-1.6, every minute | 7.0-14.8, 0.6-1.2 | #146, #181 |
  | `golem` **on** | the first golem is worth 1-2 times the smashers its price would hire | met | #147 |
  | `walk` **on** | pile to belt at most 15 s once a belt runs | met | #149 |
| `length` **on** | the tree lasts 2.5-3.5 hours | 2.9, 2.7 next to a busy fist | #152, #184 |
| `empty` **on** | the mountain is empty after 2.8-5 hours, and there is something to buy for 90 % of that | 3.0 hours, 2.8 next to a busy fist | #152, #184 |
| `pays` **on** | every purchase raises the flow home, the income or its own job by 2 %, or opens something new | met | #184 |
| `hires` off | the last 20 cost 20-60 s of income | more for a group of 9 | #152, open |
  | `keep_up` **on** | no belt, lift or pipe carries less than the crew brings for over 60 s | 3 s at most | #178 |

- **`pays` (#177, spec 08b §8) replaced `bottleneck`** ("no single limit over 10 minutes"), which made the limit move
  from stage to stage on purpose: the fires of the spec 08 playtest. `Balance._payoff` measures each purchase against
  `_yard()` just before it: "gain" (the larger of the flow home and the income, after over before) and "opens" (room,
  a depth, an era, or a new kind of hire, vehicle or machine). Something the builders put up first (`_is_built`: a
  node or machine step with `build_seconds`) is measured over the tick in which it stands (`_built_later`). A new depth
  can show a small loss (the crew spreads to it), but it opens something. Today (no fist) 239 of 368 purchases bring
  under 2 %, the first being the big mallet at minute 3 (+1.4 %); with a busy fist 242.
- **Why #179 did not switch `pays` on:** now every hire and tool helps, but not by 2 %. What misses: one more raccoon
  in a crew of 100-200 (under 1 %, pure arithmetic), the fist's nodes (for who never uses it, or mostly grabs), belt, lift
  and pipe levels (they grow by themselves, #178), vehicles, and comfort (helmets, cheaper hires, builders). #184
  answers that with prices and numbers. Until then `pays_misses` (229) is a ratchet: no step may miss more often.
- **Length and haulers pull against each other:** helping smashers made the tree last 2.4 hours at `helper_load` 0.5;
  a longer `load_seconds` needs over 5 haulers per smasher. `helper_load` 0.25 with `load_seconds` 39.0 meets both.

- **Haulers need a short walk:** without belts up to the face one smasher needed 11-17 haulers late. Since #149 the
  belts follow the face, so `haulers` holds for every minute (`BalanceTargets._too_far` has nothing to excuse).
- **The slope at the face (#149):** digging is faster than the slides, so the mountain stands at 10-18 rows a column
  there, not at `max_step` (3), and the faces are further back than a mountain at rest would say. A column lets go
  of half of what it stands too tall every `slide_seconds`, so `Balance._slope` gets steeper with what is carried
  home (`sliding`): with `q = 2 * slide_seconds * things a second / max_step`, the mean is `max_step * q / ln(1 + q)`.
  Next to the bot: minute 33 real 137-149 columns, model 143; minute 46 real 318-329, model 299 (224 before).
- **Length, bottleneck and hires were green before #143, because the model was wrong:** it let the mountain grow endlessly tall,
  so the faces hardly moved back. Now `_columns_back` knows the real shape (600 tall after the first 31
  columns, a triangle at the far end). Checked against the PO's late spec 06 save: 227,096 things gone, the real
  faces 432 columns back; the model now says 352, before it said about 149. The numbers were not retuned: the
  steps above replace them anyway.
- **The next depth can always be bought before the open
  ones are dug out** (`test_giant_depths`), so the crew never stands still.
- **Two fists (#146):** `crew` measures against a fist held down without a break, as spec 08 §4 says: it is tired
  nearly all the time. `busy_fist` plays the best player there can be, who lets go whenever it is tired. Next to that
  one the crew does about 60 % at 30 minutes and 80 % and more from minute 40 on (printed as "best", no target).
- **The busy fist and grabbing (#181):** carrying is the limit, so grabbing is worth much more than punching:
  `Balance._grab_rate` (once there is a belt) and `_fist_dig_share` (the best player does what there is too little of). At
  first (3 things in the time of 4 punches) the tree lasted only 2.1 hours; at `grab_times` / `grab_pull` = 1.5 / 6 it
  lasts 2.5. That is right at the edge of `length`: a stronger fist or grab needs #184's new prices first.
- **Measures** in each `snapshot`: `needed` (`haulers_per_smasher`: without trucks and helping smashers),
  `share` (`crew_share`), `best`, `rested` and `tired` (the fist, in smashers),
  `to_belt` (`walk_to_belt`: one way, on the level where it is longest), `gone`.
- `play` works prices out only after `Upgrades.changed`, and takes 5-second steps once nothing is left to buy.

# Length and prices (#152, spec 08 §3, 6A)

- **Result** (cheapest-first player, no fist): Depth 1 at 5 min, garage 19, belt and lift 22-23, factory 54, Depth 5 at
  72, Depth 6 at 129, the giant depths from 172 on, the last tree node at 194, the last machine level at 216, empty at
  223. With a busy fist everything comes about 4 min sooner. The bot (`tools/play.gd`) keeps pace with the
  model: at minute 113 without the fist 17.3 % gone, model 17.6 %. So a real play also ends after about 3.7 hours.
- **Prices alone cannot make the game longer:** the mountain is empty when 2,023,170 things are home, so the length is set
  by things per second (150 on average for 3.7 hours), and the crew was about 7 times as strong late. So late
  steps got smaller (hauling, lifts, pipe, belts), and the prices follow the income that is left: about a minute of it
  each, 1-2 minutes at the end.
- **What slows hauling:** `load_seconds` is 39 (was 14). With belts up to the face loading is nearly the whole trip, so
  nothing else counts as much. The wheelbarrow still fills thing by thing, one every 3 s.
- **A cart must help at once:** `cart_load_times` grows slower than what the cart holds (`test_far_belts`), and the first
  cart comes after the lift, when hauling is the limit, so that the target `step` covers it.
- **Hires in era 3** cost 143 times the era 1 price (12 in era 2) and grow slower per hire: only so do the first ones after the
  factory and the last ones of 200 cost about the same share of the income.
- **Depths:** each one must be bought before the open ones are dug out. In shares of the mountain gone: Depth 7 before 53 %,
  then one every 8 %. Prices that only look at the income bought Depth 7 too late.
- **How it was tuned:** by hand it was hopeless (a change at minute 60 moves everything after it). What worked: a
  script that plays the model with a fixed *order* of purchases and sets each price to the money that is there
  when its turn comes, and a random search over order, pause between purchases and the late values, scored with
  the targets (12 plays in parallel, about 20 minutes). Then the real `Balance.play` with the prices found.
  Keep the order of prices rising: the cheapest-first player buys in that order.
- **New in the tree:** Packing drill (golems), Power naps (rest), Diamond polisher and a third furnace level (press).
  Back racks now help **smashers** who carry (effect `rack`): haulers had too many steps.
- **The model packed too well:** golems' bundles multiplied the hauling without end once loading took long. `_packing`
  counts bundles a second now and `_with_bundles` what they save; a bundle takes `pack_seconds` (10) in `pack_stamps` (4).

# Length and prices, hiring in groups (#184, spec 08b §8)

- **Result** (cheapest-first player): without the fist the tree lasts 2.9 h and the mountain is empty after 3.0 h,
  next to a busy fist 2.7 h and 2.8 h; longest wait 3 min. The busy fist is the shorter game: tune `empty` against it.
- **About 3 hours, not 3.7** (PO, 2026-12-23): with every purchase paying off, 3.6 h and more only fitted by making
  the middle drag (lift at 30 min, factory at 1.5 h). The pacing bounds of `test_balance` moved with it: lift and
  motor by 26 min, factory within 57 min of the workshop, a crew of 55 at 90 min (was 80).
- Hiring in groups was here until #214 (below); "Send one away" still sends one and saves count raccoons.
- **Judged by its own job** (PO, 2026-12-22): `Balance._jobs()` holds one number per thing something sold makes
  better (bigger is better); `_payoff`'s "gain" is the best of flow, income and every job. Selling something with a
  new kind of effect means adding its job there, or `pays` fails for it.
- **Machine levels pay** (`MachineRules.level_pays` 0.025, `Machine.levels_pay`: lift, belts, depth belts, pipe):
  `Machines.pays_factor` is part of `Upgrades.press_factor`. The card says "Junk pays 2.5 % more." Old saves get it
  for the levels they own.
- **Also changed:** `walk_speed` 200 > 256 (else the walk to the belt is too long late in the game; above about
  257 the belt home no longer halves the first trip), `load_seconds` 39 > 37, `most_lanes` 8 > 10. Prices are
  retuned.
- **Targets:** `empty` and `pays` are on; `length` is 2.5-3.5 h. Still off: `hires` (late group hires cost more
  than the 20-60 s of income wanted) and `step`.
- **Trucks, diggers and catapults** pay off only by their own job: late they bring under 1 % of what comes home.
- **How it was tuned:** a throwaway script scaled prices with a few factors (by price size, hires by era) and
  hill-climbed on the targets **and the pacing tests of `test_balance` and `test_giant_depths`** (the targets alone
  missed a lot). Then it raised the upgrades that came within reach all at once, leaving what digs and the depths
  where they were. Verify at `step` 0.25 with both players; give `play` a limit of a few hours.

# Why people are faster than the model: paid without being carried (#144)

- **Measured with `tools/play.gd`**, a bot that plays the real game with the model's buying rule and prints every
  minute what was really done next to what the model says for the same crew. First junk pipe (40,000) bought after:

  | Model | Real game, no fist | Fist held 30 % of the time | Fist always held |
  |---|---|---|---|
  | 53 min | 42 min | 27 min | 15 min |

  The last thing in the tree (junk pipe level 3): model 123 min, fist 30 % 34 min, always 22 min (finds clicked
  in both).
- **The cause is `Main.press_overflow`** (spec 07 §4): above `most_loose` (5,000) loose things the oldest are pressed
  and **paid** at once, although nobody carried them. The model does not know it. Two ways in:
  - **The fist** has no pile limit: from about minute 5 it fills the ground to 5,000, then every punch is paid
    directly (held all the time, minute 6: 109 things/s pressed, 103 of them overflow).
  - **Late, the smashers too, without any fist:** the pile limit per level grows with what haulers carry
    (`pile_per_carry`). At 1,212 a level and 7 levels it is 8,484 together, more than 5,000, so the piles are
    pressed away before they are full and the smashers never stop. On the PO's late save with everything bought:
    1,173 things/s pressed, 992 of them overflow; the haulers could bring about 135.
- **The crew's part is closed (#145):** all piles together hold at most 3,000, the catapult and the golems wait for
  room, and at most `PitRules.waiting_most` (400) things wait at each belt's start, level belt and lift stop. A bot
  playing 50 minutes without the fist: nothing is paid without being carried, in any minute.
- **The fist's part is closed (#146, #181):** with stamina it knocks loose far less, and at a full pile it grabs and
  throws home instead. The rule that made punches weak over 1,700 extra things is gone (#181). With perfect rhythm
  (`tools/play.gd` `fist=best`, which grabs while the ground's pile is full) nothing is paid uncarried in 60 minutes,
  and at most about 2,700 things lie around (3,700 before).
- **What the bot says now** (real game next to the model, no fist): 60-90 % of the model's hauling up to minute 35
  and about 60 % after it, mostly because of the longer real walks (see "Targets").

# Machines keep up (#178, spec 08b §4, choice 1A)

- **`Growth`** (src/pit/growth.gd, pure logic, `Pit.growth`): what the builders added by themselves, in steps of
  four kinds: `LANE` (one more lane on every belt, home and along the depths, up to `most_lanes`, 7 since #179, 8 since #183), `BELT` (one
  more belt home, once the lanes are full, up to `belt_spots`), `PLATFORM` and `PUMP` (the lifts' load and the
  pipe's rate times `grow_factor`, 1.5, each). `want(kind)` starts a job, `tick` finishes it after `grow_seconds`
  (6, quicker with the tree's `build`) and emits `grown`. One job per kind at a time. Numbers in `pit_rules.tres`
  ("Growing by themselves").
- **What counts it:** `Belts.lanes()`, `most()`, `pipe_rate()` and `Lifts.load_limit()` add the steps to what was
  bought, so the signs, the flow bar, the cards and the balance model all see it. Levels bought are a head start.
- **When it grows (game, #213):** `Belts._grow_where_full`: more has waited at the machine, without a break for
  `grow_after` (15) seconds, than it carries in `grow_waiting` (5) seconds or three quarters of `waiting_most`
  (`_stays_backed_up`); then it counts anew. One delivery never does it. Lift stops grow the pump first while there
  is a pipe (they take turns), else the platform; not while the lift stands full at the top (`top_full`).
- **You see it:** the builders walk to the home belts' start (`Belts.sites`) or the shaft (`Lifts.needs_builders`);
  `Conveyors` shows a rising board ("+1 lane", "+1 belt", "Bigger platform", "Stronger pump", `grown_boards`) for
  `GROWN_SECONDS`; the Machines card says "Grown by itself: 2 more lanes" (`MachineYard.grown_note`). Every lane is
  drawn `LANE_RISE` behind the one before.
- **Saving:** `"growth"` in the save (`Growth.to_save`: the steps, then each job's progress, -1 for none). A save
  without it (spec 08 and older) has nothing grown; it grows again within seconds if it has to.
- **The model:** `Balance._grow` checks once a second: the lifts and pipe carry less than the crew brings
  (`min(haul_rate, dig_rate)`), or the belts with the trucks: it wants a step, as the game does. `longest_held` is
  the longest stretch a machine carried under `HELD_SHARE` (98 %) of that: the target `keep_up` (at most 60 s) is
  on. Without growing it would be minutes at a time (`test_growth`).
- **What it changed (no fist):** carrying is the limit nearly the whole game. The mountain is empty after 199
  minutes instead of 223, the tree is bought out after 180 instead of 194; 229 of 368 purchases still bring under 2 %
  (239 before): the belt, lift and pipe levels now only save the builders work. Late hires cost 15 s of income and
  the cart (71 min) makes the crew carry only x1.01, because carrying is now the limit when it is bought. So `empty`,
  `hires` and `step` are switched off until #184 (length and prices).

# Belts get loaded, the start, the road (#183, spec 08b §4, §7)

- **Found in the running game (A6):** a bot game (`tools/play.gd`) showed empty depth belts beside full heaps from
  minute 46. The cause was the lift: it loaded at one stop a trip, so its stops stayed full, the platform grew
  nonstop (it was never full) until its load overflowed and the lift took nothing more. Now a loaded lift with room
  goes on to the stops above that have something waiting (`Lifts._next_stop`), of equal piles it picks the deepest, the
  platform grows only when a lift went up full (`Lifts.ran_full`), and a load is never more than `Lifts.MOST_LOAD`.
  Replaying the save from minute 55: the jam cleared within a minute, the depth belts were blocked 0-4 % of the time.
- **Set down beside the belt:** a hauler whose load is beside a running depth belt (`BeltLoader.beside`, `Belts.loader`) puts it on the
  band there (`BeltLoader.set_down`, `BeltLane.has_room`/`set_down`, within `SET_DOWN_REACH`), not on the heap at its start.
  What has no room goes to the start as before.
- **Things fall onto the belt (A4):** where a depth belt reaches its face (`BeltLoader.reaches_face`), a share of what comes
  loose over its band or just past its start (`belt_catch`, 0.2, in `pit_rules.tres`) lands on the band
  (`Debris._caught`, `BeltLoader.catch`, counted in `caught`); finds never do. The model knows it
  (`Balance.caught_share`: less is carried by paw). 0.3 made the home belts too short late in the game (`keep_up`
  missed), so `most_lanes` is 8 now.
- **A better start (A7):** the first `start_hires` (8) smashers and haulers cost `start_hire_share` (0.6) of
  their price (`shop_rules.tres`); later ones cost as before. The first 5 minutes earn about 35 % more.
- **The paved road (A9):** 65,000 and 600,000 instead of 85,000 and 740,000; it is a building now (40 s): the builders
  lay it from home outwards (`Backdrop.lay_road`, `MachineYard.build_sites`), and on it raccoons walk `road` times
  as fast (1.25, 1.57; `Upgrades.factor(&"road")`, `Gremlin.on_road`), past their top speed, so their loads also grow
  (`_load_factor`). The model counts the road in every walk on the ground (`Balance._road_walk`).
- **Length:** the catch and the cheap start make the game a bit shorter: the tree lasts 2.6 hours, 2.4 next to a busy
  fist. The `length` target is 2.3 hours at least until #184 (prices and length) lengthens it again.

# Belts run at their speed (#241, spec 08d choice 1A)

- A belt always runs at `speed()` (its levels); `Belts._fit` only eases a change in (`belt_ease` px/s each
  second), so a belt never races (the rush went in #240).
- Lanes follow the crew (spec 08c §5): what came to a pile is averaged (`_coming`, `belt_fit_seconds` 20; loads set
  down or caught on a belt count too) plus the pile over `belt_drain_seconds` (12); one more lane once the ones in
  use would be more than `belt_lane_fill` (0.7) full. With little junk a belt looks thinner (PO's choice).
- `per_second()` is what the machine can carry at most: signs, the flow bar, growth and the balance model use it.
- Tests of how a belt carries set `belt_fits = false` on a copy of the rules (all lanes); `test_belts_fit` covers this.

# Back-pressure: full belts and lift stops (#145)

- **A hauler at a full belt start or lift stop keeps its load** (`Belts.is_full`, `Lifts.takes`) and goes on: to the
  next belt, up the ladders, or all the way home (`Carrier._past_belts`, `_past_lift`, forgotten with the load).
  It decides on arrival and only walks on, never back. So more haulers always bring a bit more home.
- A belt along a level stops while its outlet is full; the lift keeps its load at the top while the home belt's start
  is full (`Lifts.top_full`; without a belt: `Shaft.TOP_PILES` times as much may lie up there); the pipe pauses.
- The model knows it: `Balance.rates` adds what goes past a full lift or belt on foot, at the longer trip's rate.
- **A belt carries what its sign says at any frame rate:** `Belt.advance` puts on as many things as it made room for.
  Before, at most one per lane and frame: a fast belt at 30 fps carried 15 a second instead of 27.
- **Numbers:** belts 320 px/s (216), the hand crank 0.6 of it (else a fair crew earned less with the belt than
  without), lift platform 88. How far belts reach: the next section.

# Belts to the far end (#149, spec 08 §5)

- **Reach:** Depth belts come in era 2 now and reach 4,000; 17 more levels (era 3) add 4,000 each, the last one ends
  at column 1,800 (`belt_reach` in `machines.tres`). Steps of 4,000 because a player who buys each when the model does
  then never walks over 15 s, and a smasher always keeps at least 2 haulers busy. Old saves keep their levels and reach further.
- **Too short:** `Belts.short_by(level)`, `most_short`. A sign at the belt's end (`BeltSigns.short_sign`, when pointed at) and the
  Depth belts card (`MachineYard.note_of` through `MachinesPage.note_of`) say "The face is 800 further on".
- **`BeltLane`** holds thousands of things without touching each one every frame: they all move as one (`run`), only the
  ones closed up before a full outlet are kept apart. `test_far_belts` compares it with moving every thing.
  `Conveyors` finds what is in view by binary search and from far away draws every n-th thing (`drawn_every`).
- **Never loop over things on a belt each frame** (`Belt.things()`, `spots()` are for saving and tests).
- **Trying it:** `DugMountain` (tests/) digs the mountain back to a column; `late_game` makes a save near the end of a
  game. `tools/play.gd -- dug=1400 buy=0` and `tools/bench.gd -- dug=1400 warm=50` start from it. Seen there: 200
  raccoons dig from column 1,400 to the end and everything rides home; the lift is the limit. 10-40 of 149
  haulers were walking between depths at any time (minutes each way); `spread_slack` (#150) makes it fewer.
- **Tuned with it:** wagons take longer to load (`cart_load_times`) and hold more, or a smasher would need under 2
  haulers next to a belt; Jackhammers cost 82,000 / 148,000 and hit harder.

# Giant depths (#150, spec 08 §5)

- **`Depths`** (src/pit/depths.gd) is the geometry, `Pit` asks it: depths 1-6 lie `level_rows` (12) apart, from
  `giant_from` (7) on `giant_rows` (88), so depth 12's floor is row -600, the bottom (`is_bottom`). `y_of` turns a
  place in levels (2.5 = half way from depth 2 to 3) into pixels, `levels_down` the other way. **Never multiply a
  level by a height**: use `level_row`, `level_y`, `spacing(level)`.
- **The wall above a giant floor** is 88 rows; the crew reaches the lowest rows and the rest slides down, as on the
  small depths. The wall is a slope, so a thing knocked loose high up lies to the right of the face below:
  `Debris.throw` lets it roll down to in front of the face of the floor it lands on (`DOWN_THE_SLOPE`).
- **Riding:** a raccoon without a load takes the lift for ways of `ride_rows` (40) and more, `raccoons_a_rider` (8)
  stand where one bear does (`Gremlin._rides`, `_ride`; `Lifts.call_lift(..., small)`). Shorter ways, and with a load
  past a full lift stop, it climbs. `Lift.at` is still in levels, but the lift moves in pixels, as fast everywhere.
- **Ladders** hold `ladder_climbers` per `ladder_rows` (72) of height (`Pit.climbers_each`): else two raccoons would
  block a ladder to the bottom for minutes.
- **Spreading:** `spread_slack` (0.2, once a giant depth is open: `Depths.slack`): a level that lacks no more than a fifth of its share gets nobody, so
  few are on the minutes-long way. The bot with 200 at column 40 and 1,000: all 13 faces move, 310-440 things a
  second come home (model 451), 11-27 of 149 haulers between depths.
- **Prices:** depths 7-12 cost 190,000 to 850,000; with them two winches, a platform and two pipe levels, because
  a trip from the bottom is eight times as long as from depth 6.
- **Only the top of a load is drawn:** the biggest platform holds 408 things; `Shaft.LOAD_SHOWN` (56) and
  `PILE_SHOWN` are in the scene, the rest wait outside it (`Shaft._set_aside`). Speed: [speed.md](speed.md).
- **Trying it:** `tools/bench.gd -- dug=700 warm=40 level=12 zoom=0.25 shot=<png>` looks at the bottom.

# Balance (#95, spec 06 §6)

- **Stages:** `Balance` (src/shop/balance.gd) sends every thing through four stages (`Balance.Stage`):
  DIG (`smash_rate`), HAUL (`haul_rate`: haulers' round trips per level, `trip_seconds(level)`, trucks take
  the ground's share), LIFT (`_lift_rate`: the lifts, or haulers climbing the ladders before there is one)
  and BELT (`belt_rate`: the belts home, and in era 3 one along each level). Every level gives the same
  share; `rates()` turns each stage into what it lets through for the whole quarry, `flow()` is the
  slowest, and `income()` pays the press for that. It builds its own `Pit`, `Lifts` and `Belts` (no grid)
  so it uses the game's own formulas (`Lifts.speed`, `Belts.per_second`, `Pit.most_ladders` ...).
- **Faces move back:** `removed` counts what was carried; `face_back()` is how far the faces moved back
  for it: the mountain keeps its slope (`_slope`, "Targets" above), and every
  open level below gives a full column more (the shape since #143: "Targets" above). The walk grows unless a
  belt starts near the shaft.
- **Smashers** count only as many as the faces have room for (`GuideRules.crowd_per_row` per row they
  reach, per level): the "too little room" hint.
- **The rule:** `bottleneck()` is the slowest stage. `play` takes a `snapshot` every minute (rates, limit, income,
  crew, levels, how far back, the walk). `test_balance` checks the ramp of §6 with them, `test_balance_targets` the
  targets (the stretches of one bottleneck, `single_bottleneck`, went in #177).
- **What #95 tuned** (the model first, then the data): the first lift was weaker than the ladders it
  replaced (8 things a trip: 1/s against 25/s), so buying it cut the income from 48 to 8 a second. Now: a
  platform of 40 (Bigger platform +30/+90/+210), 400 px/s (Fast winch ×2/×4/×6), 0.5 s a stop; belts 216
  px/s with things 18 px apart (12/s; Faster belts ×1.5/×2.5/×4); the lift 600 and the belt 700 so they
  come at 19-21 minutes; Level 1 costs 20 (bought at 6 minutes); Flats cheaper steps; hires ×1.5 in era 2
  and ×2.5 in era 3 (`ShopRules.hire_era_factors`).
- **Result** (cheapest-first player): Level 1 at 6 min, lift and belt at 19-21, four levels at 45, six
  levels, belts along them and a crew of 186 at 90, everything bought at 115 min; longest wait 99 s;
  longest single bottleneck 8.5 min; the last 20 hires cost 25-52 s of income.
- **Digging is never the limit:** the crew knocks loose 10-40 times what can be carried (smashers never
  wait; the rest lies in piles). Bears, golems, catapults and the dig upgrades raise digging only. Spec 06
  §6 wants digging to be a limit too: that needs the PO (weaker digging, or digging that waits for piles).
- **The face is a wall for loose things (#132):** below the ground a flying thing has a left wall (the
  shaft, `Pit.left_edge`) and a right one, its level's face (`Pit.right_edge`, set when it is thrown,
  needs `Debris.grid`). Before, a thing that bounced off a head to the right could land inside the junk
  past the floor, and a hauler walked there on air (`test_37_floor_underground` failed now and then).
- A long belt never runs so slowly that a thing rides longer than `belt_ride_seconds`: with a small crew at the
  far end, junk would otherwise take minutes to get home.
  A loaded lift never waits at a stop for what trickles in (#240): a belt feeding it kept it parked for minutes.

# Hiring one at a time (#214, spec 08c §6)

- Groups and the era price factors are gone: a hire costs `first * growth^count`. `smasher_growth` 1.13 and
  `hauler_growth` 1.125 keep a smasher within about three haulers. `golem_price` 1500 keeps the golem worth 1-2
  times its price in smashers.
- The Hire menu says which job is short (`CrewControl.short_job`): "Piles are growing" (`Guide.is_piling_up`) or
  "Room for more smashers" (`Guide.is_cleared_up`, `pile_gone_share`).
- Until #215 retunes every price the game is far too short, and these checks are off or pending: the targets
  `step`, `pays` (allows 130 misses), and two `pending` tests in `test_belts_loaded` and `test_growth`.

### Calibrating prices (#215)

- `tools/timetable.txt` says at which minute each level is bought (`name@minute`); the crew curve is `CREW_AT` in
  `tools/calibrate.gd`. The tool plays the model to that plan and writes what was earned between two purchases as
  the price, into the tree, machines and shop rules: `godot --headless --path . -s tools/calibrate.gd -- stretch=1.025`
  (about 3 min; `stretch=1.01` wrote the current data). Then run `test_balance` and `test_balance_targets`.
- Hire prices are a table per job (`ShopRules.curve_price`): one growth factor could not follow an income that
  rises 100,000-fold. A smasher costs at most about three times the hauler hired as late as it.
- Keep every level list as long as it is: the model can only buy levels that have a price (the tool refuses to
  shorten one). Each machine level costs more than the one before.
- In the model the mountain is empty after 2.8-3.0 h. The real crew is slower than the model, never faster.
- Prices never fall, so a long pause in the plan makes every later purchase dear and the last hires may not be
  affordable before the mountain is empty. Change the plan in small steps and run the tests after each.
- **To get about 3 h with full belts** some digging and carrying upgrades take smaller steps than +25 % (PO,
  2026-12-27). Also turned down: the fist's biggest punches (about half), bear hits (half), golem stomps (much
  rarer and narrower), the catapult's crater (about half) and loading (a quarter slower).
- **Still missing** (targets off in `data/balance_targets.tres`): `shortage` (spec 08c §10: early on and when the
  piles are gone, more than 5 hires or 2 minutes of income are needed to fix one), `haulers` (the target of
  2-6 haulers per smasher is missed late in the game), `step` (some hauler upgrades give less than x1.25, as decided).

### The bot's run at the end of spec 08c (2026-12-28)

`tools/play.gd -- minutes=200 finds=1` (no fist; it buys the moment it can): the mountain is empty after 155
minutes (2.6 h; the target is 2.8-3.5), all 369 things are bought by minute 125, the longest waits for a purchase
are 2.1 and 2.9 minutes. Home belts 64-95 % full (80 % at the end, target 70), junk held at most 41 s (60), at
most 4 % of smashers carrying at a pile that is not full (10). A player is slower than the bot; the playtest
decides about the length.

## The belt signs' warning (#235)

- The red "!" shows only when longer depth belts can be bought now (`BeltSigns.can_lengthen`); the pointed board says
  in one line what helps (`help_line`). More lines do not fit under the walkway of the depth above (`test_62`).
