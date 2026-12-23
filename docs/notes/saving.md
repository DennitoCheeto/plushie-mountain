# Saving

- `SaveFile` writes one binary file (`user://save.dat`, Godot's `store_var`) behind a short text mark and a
  `version`. It is written to `save.dat.new` first and then renamed, so a crash while writing keeps the old
  save. A missing file, another file, a broken one or another version all mean a fresh start (with a warning).
- `Main.save_data()` gathers everything (`GameSave.data_of`, src/main/game_save.gd; loading what lay
  around and what was carried is `GameSave.load_loose`); each part has its own `to_save()` / `load_save()`:
  `MountainGrid` (per column how many first things are untouched + the ids above them, removed count, columns still sliding),
  `Stock`, `Upgrades` (levels **by name** and the skill tree by node id, so new items and nodes keep old saves working; clamped on load; saves from before the tree are converted),
  `Debris` (loose thing ids and spots; things in the air are saved where they will land), the gremlins'
  x positions (and each smasher's spread), what each hauler, smasher and bear carries (`loads`, `smasher_loads`,
  `big_loads`, #116: smashers carry at a full face; older saves have none), and the view.
- Loose drawings carry `Mountain.THING` (their id) and `Debris.KIND`; `Mountain.drawing_of(id)` draws one again.
- Since #113 at most `MountainRules.most_loose` things are loose: a save with more (the spec 06 playtest save
  had 115,000) presses the ones lying longest while loading, without drawing them, down to
  `Debris.press_goal`; their worth arrives as diamonds and they count as removed. Finds are always laid down.
- The grid is loaded **before** the mountain enters the tree: the drawings and the far picture are then
  built from it as usual. Hires are made from the upgrade levels; saved spots are used where present.
- When: every `Main.AUTOSAVE_SECONDS` (30), on the window's close request, and on Esc. A full save of the
  2-million-thing world takes about 0.5 ms (15 KB after 3,000 digs; #88), so autosaving does not stutter.
- **Only the real game uses the player's file:** `Main.save_path` is set in `_enter_tree` only when Main is the
  tree's `current_scene` (true for the started game and after `reload_current_scene`, false under GUT).
  Tests set their own path; `test_11_saving` compares `save_data()` before closing and after starting.
- "Start over" (`SettingsCorner`, bottom right) asks first; yes erases the file, clears `save_path` (so the
  old game is never saved again) and reloads the scene.
- Settings (#114): `"settings"` = `ScreenShake.to_save()` (the shake slider); missing in old saves = full.
- The fist's stamina (#146): `"stamina"` = `Stamina.to_save()` (the share left); missing = rested.
- Cracks (#181): the mountain says `"heavy_hits"`; missing = 12, its cracks are converted. A handful in the air is saved as
  lying where it was grabbed. `quake_fist` without `small_quake` (before #181) gets that one too.
- The Foreman (#122): `"foreman"` = `ForemanTalk.to_save()` (`on`, `said`). A save **without** it
  (from before #122, `Main._ready`) sets `catching_up`: on his first look everything that already
  happened counts as said, so an old game is not explained from the start. Missing = on.
- Level pins (#123) were removed in #176: an old save's `"pins"` is ignored and not written again.
  A raccoon sent away is just a lower hire level in `"upgrades"` ([crew.md](crew.md) "Crew control").
- Golems (#147): `"golem_levels"`, `"golem_loads"`, and `"packs"` in `"loose"` (which bundle each thing is in);
  missing = golems on the ground, nothing packed.
- New tree nodes (#151): `"tree_new"` in `"upgrades"`, the nodes marked NEW; missing = nothing is new.
- Machine levels (#148): `"machines"` in `"upgrades"`; missing = the old tree nodes become levels
  ([machines.md](machines.md) "Saving").
- The Work page (#144): `"work"` = `WorkLog.to_save()` (totals per kind); missing = counting starts now.
- Statues: `Upgrades.to_save()["statues"]`; the finds out in the world: the grid (`find_ids`) and
  `save_data()["finds"]` (how many turned up, seconds to the next) ([finds.md](finds.md)).
- Cracks (#117): the grid saves `crack_ids` + `crack_hits` (cracked big things) and `broken` (big things
  that broke into junk, lying, carried or still in the mountain); missing in old saves = none. Covered by
  `test_cracks` and `test_16_heavy`.
- **Adding something that must be saved** (tree, base, vehicles): give it `to_save()` /
  `load_save()`, add it to `GameSave.data_of` and the loading in `Main._ready` (or `GameSave.load_loose`), tolerate a missing key
  (old saves), and extend `test_11_saving`. Raise `SaveFile.VERSION` only when old saves cannot be read.

## Saves from before the pit (#98)

- Spec 04 and 05 saved the mountain as `heights` + `ids`: 400 columns (plus the apron) of up to 120 things,
  no pit, id = row x 400 + column. `OldSave.converted(saved, grid)` (src/save/old_save.gd) turns such a save
  into today's form in `Main._ready`, right after the untouched big mountain is made and before anything is
  loaded from the save. Everything without thing ids (stock, upgrades, tree, statues, crew spots, view,
  vehicles) is left as it was.
- Same cell size, same `face_x`: old cell (column, row) is the same spot in the big mountain. Every old id
  becomes the big id of that cell (`OldSave.new_id`), in the grid, `loose`, `loads`, `truck_loads`,
  `digger_loads` and the waiting finds. So nothing is in two places, and a thing's look and heaviness
  follow from the same cell as before.
- Each old column goes on top of the untouched pit: its untouched bottom stays `kept`, the rest (dug, slid)
  is the tail, plus whatever the big mountain has above the old column's **first** top. Columns past 400
  are untouched. `removed` stays, so the counter keeps what was removed.
- **The old game used other random numbers** (`hash(Vector4i(column, 0, 1, seed))`, before #88's
  `noise_of`), so the old mountain first stood a little differently. `OldSave.first_heights` works the
  old shape out the old way. Where the old front first stood taller than the big one, those things stay
  and are added to `total` (saved as the grid's `extra`, a few hundred), so `count() + removed = total`
  holds exactly. The grandfather clock keeps its old id (saved as the grid's `clock`).
- A mountain that does not add up (ids vs heights, or an untouched part taller than the old shape) is left
  alone with a warning: the big mountain starts untouched and the rest loads, as before #98.
- Tests: `tests/unit/test_old_save.gd` (made-up old mountain, dug and slid) and `test_11_saving` with two real
  saves: `tests/data/spec04_save.dat` (#77) and `tests/data/spec05_save.dat`, written by the spec 05 game
  (40766ee, a worktree) after playing on from the spec 04 save with 4 more smashers and haulers and more
  tree: 9,713 things removed, a waiting find.

## Saves from spec 06 (#124)

- A spec 06 save already has the big world: it loads as it is. What spec 07 added is missing and starts
  as for an old game: full shake, no pins, nothing carried by smashers or bears, no cracks, and the
  Foreman catches up (everything that already happened counts as said). The belt node now needs the
  crank belt: a save with the belt gets it (`Machines.load_old`).
- `tests/data/spec06_save.dat` was written by the spec 06 game (e1c1974, a worktree, a one-off script not
  kept) after playing on from the spec 05 save for four minutes with the pit open to level 4, 21 smashers,
  10 haulers, 3 bears, 2 lifts and 2 belts. Nothing stopped the piles growing then: 41,930 things lie
  around. `test_11_saving` loads it: the extra loose things are pressed and count (finds stay), a pile
  bigger than the new limit stays and is worked down, and it saves and loads again the same.
- `test_closing_and_starting_continues_exactly_where_it_was` also covers everything new in spec 07: a
  cracked big thing, a smasher and a bear carrying, the shake slider, what the Foreman said, a pin, the
  wide belt's lanes and the junk pipe.

## Saves from spec 07 (#148, #154)

- Two real saves, both written by the spec 07 game (8e8bca2, a worktree, one-off scripts not kept):
  `tests/data/spec07_save.dat` (#148, every belt, lift and pipe node, Level 6 half dug) and
  `tests/data/spec07_full_save.dat` (#154): played on from the first with **all 56 nodes** of the spec 07 tree
  at their last level, the vehicles at theirs, 8 more smashers, 16 haulers, 2 bears, 2 golems, then three
  minutes of play (103,561 things removed, 4,647 lying).
- `test_11_saving` loads both: every bought node is still bought (in the tree or as a machine level, see
  [machines.md](machines.md) "Saving"), the spec 08 nodes wait to be bought, the fist is rested, the Work page
  starts at zero, and it saves and loads again the same. The full save has a little more lying around than the
  game keeps (`Debris.press_goal`): 147 things go to the press while loading and count.

## Saves from spec 08 (#185)

- A spec 08 save loads as it is. Changed on the way, on purpose: big things take 24 hits instead of 12 (cracks are
  counted anew), whoever had the Quake fist also has its new first part (`small_quake`), the level pins are dropped,
  and no machine has grown by itself yet (`"growth"` missing).
- `tests/data/spec08_save.dat` was written by the spec 08 game (c3e41a2, a worktree, a one-off script not kept)
  from the spec 07 full save: spec 08 nodes and machine levels bought, two golems, raccoons pinned to Depth 2,
  the fist tired, two minutes of play.
