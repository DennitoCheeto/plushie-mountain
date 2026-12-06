# The quarry: shaft, levels and ladders (#89, spec 06 §4, §5)

- **The shaft** is dug into the apron (the hard ground in front of the pit): its last
  `MountainRules.shaft_columns` (3) columns, from the ground down to `MountainGrid.shaft_bottom`.
  Those cells are open air (`in_shaft`, `is_open`), so the pit's first column can be dug from the
  side, and `depth` counts the shaft as air. The apron's stacks still start on the ground: things
  lying there lie on the shaft's deck. An empty column never slides (`_slide_target`): before, an
  empty apron column next to a dug-out pit column would have tried to slide nothing.
- **Levels** (`Pit`, src/pit, pure logic): level 0 is the ground, level k's floor is row
  `-k * PitRules.level_rows` (12). `levels()` = 1 + `Upgrades.levels_open()` (the built `levels`
  bonus). Each "Level N" tree node (Dig branch) is a building (`build_seconds`): buying it is a builder
  job, and while it runs the shaft shows dug that far (`digging`, `shaft_y`). `Main` copies
  `pit.shaft_bottom()` into the grid every frame. `level_y`, `level_at` (nearest floor),
  `level_under` (first floor at or below a y: where a loose thing lands), `left_edge` (the shaft's
  far wall, for every level below the ground).
- **Walking on a level:** a level is a flat floor like the ground: `Gremlin.floor_of(level)` =
  `level_y + walk_depth` (the lane). `Shaft` (src/pit) draws plank walkways from the shaft's far wall
  to each level's face (`walkway`), posts down to the junk where there is air below, the timbered
  hole, the ladders and the headframe (`tools/art/pit.js`: `ladder`, `planks`, `post`, `headframe`).
- **Climbing:** `Gremlin._travel(to)`: walk to the middle of the shaft, `Pit.enter` (a ladder with
  room, or NAN: wait), walk to the ladder, climb at `Pit.climb_speed()`, `Pit.leave`. While on a
  ladder `floor_y` is its y, it cannot be bonked (`is_climbing`), and it shows its walk pictures
  (its own climbing pictures come with #96). `level` is the level it stands on (the one it left
  while climbing), `goal` where its job is. A bonk below the ground never flies past the shaft wall.
- **Smashers** aim at `floor_row()` + 0..`reach_rows`; `stand_x` uses that row's face (cached per
  grid, strength and level) and never goes past the shaft wall. Bears and golems stay on the ground
  (bears ride the lift, #90).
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
- **Saving:** the levels are tree levels and jobs; `"ladders"` (`Pit.to_save`), `"smasher_levels"`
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
  (and the ground) and counts them like smashers for the haulers. Golems stay on the ground.
- **Saving:** `"lifts"` (`Lifts.to_save`: each lift and its load as thing ids, the piles) and
  `"big_levels"`. Riders are not saved; a bear starts again from the level it got on at.
- Art: `lift` (the pallet platform, floor row 26) and `liftframe` in `tools/art/pit.js`. Clip:
  `tools/clip.gd ... with=big_mallet,level_1,level_2,workshop,ladders,lift smashers=8 haulers=10
  bears=2 home=-900 follow=shaft look=500,1150 crop=1920x1080 zoom=3` (a lift in `with` stands at once).
- `main.gd` is at the 1000-line lint limit: move something out before adding to it.
