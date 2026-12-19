# The Machines menu (#148, spec 08 §5)

- **What is where:** the skill tree makes raccoons, the fist and the base better; everything built in the pit
  (shaft, ladders and lift, belt home, depth belts, junk pipe) has levels in the Machines menu, next to the
  vehicles. Code in src/machines, the data is `data/machines.tres`.
- **The data:** `MachineRules` holds a `Machine` per card: `id`, `title`, `line`, `picture`
  (`PixelArt.MILESTONE_NAMES`, or a vehicle's own art), `needs` (machine -> level) and `steps`, **one ordered
  list of levels** (`MachineStep`: `id`, `title`, `era`, `price`, `effect`, `value`, `opens`,
  `build_seconds`). A vehicle has no steps but an `item` (and `level_item`) of the shop rules.
- **A new machine or level is only a new entry there.** A level that does something new needs an effect in
  `MachineStep.FACTORS` (multiply) or `BONUSES` (the biggest counts), words in `MachineText.value` and someone
  who reads it. `test_machines` checks the data: unique names, every value more than the one before, prices and
  eras that go up, words the pixel font can write.
- **`Machines`** (`Upgrades.machines`): `level`, `next_step`, `price`, `missing` (what it needs), `is_open`,
  `factor` / `bonus` (standing levels only), `level_up`. The next level is
  **the first one not owned**: levels are saved by name, so a level can be put in between later, and an old
  save may have gaps; they are filled first.
- **Prices:** a level left from an earlier era costs more, as a tree node does (`TreeRules.era_growth`). #148
  moved the nodes in the order and at the prices the balance model bought them, so the whole play stayed the
  same to the second. `Balance` buys machine levels like tree nodes, by step id (`depth_1`, `lift_1`, `motor`).
- **Depths** take the builders `build_seconds`; `Machines.tick` digs, `finished` tells
  `MachineYard`, which shows "Depth 2 is open!" and spreads the crew.
- **They grow by themselves** (#178, spec 08b §4): a full belt, lift stop or pipe gets a lane, a belt, a bigger
  platform or a stronger pump from the builders (`Growth`, [pit.md](pit.md) "Machines keep up"); the card says "Grown
  by itself: 2 more lanes" (`MachineYard.grown_note`). Belt, lift and pipe levels bought are only a head start now
  (what they add need not grow); Depth belts (reach) and the shaft (depths) still open new ground. See #179, #184.
- **The shaft goes to the bottom** (#150): 12 depths, the last six giant; the yard says so at the last one
  (`MachineYard.BOTTOM_NOTE`). (The Crew menu's Depths tab that listed them went in #176.)
- **The cards:** `MachinesPage` (a scrolling grid, three in a row; nine cards fit without scrolling,
  `test_53`) and `MachineCard`: picture, level, "Now: ...", "Next: ...", one button. Locked ones say "Needs
  Shaft, level 1" or "Opens in era 2: Garage".
- **What the yard has to say** (#149): `MachinesPage.note_of` (set by `MachineYard`) adds a line to a card, so far "The face is
  800 further on" for the depth belts.
- **Clicking in the yard** (`MachineYard`, src/main): `machine_at(point)` finds vehicles, pipe, belts, lifts and
  ladders, shaft, front to back, and `Menus.show_machine(id)` marks its card gold. A find and the shrine come
  first, and so does **the fist: where it can take something, the click is a punch**. Carts are not clickable
  (they move with their haulers).
- **Words:** places in the pit are "Depth 1", "Depth 2"; "level" is only said of upgrades (`test_53` reads the
  texts). In the code the pit still counts `level`s (`Pit.levels()`, `level_y`); 0 is the ground.
- **Keys:** M opens Machines, S the statues (M before #148).
- **Saving:** `Upgrades.to_save()["machines"]` = `bought` (step ids) and `building` (`[id, seconds left]`).
  A save without it is from before #148: `Machines.load_old` turns the tree's nodes into levels by
  `Machines.OLD_NODES`, a depth being dug keeps its time. `tests/data/spec07_save.dat` was written by the
  spec 07 game (8e8bca2; a worktree, a one-off script not kept) with every such node bought and Level 6 half
  dug; `test_11_saving` loads it.
- **Tests** give machines by the old node names: `GearKit.give(gear, {"level_1": 1, "lift": 2})` sets exactly
  that, `GearKit.add(gear, &"lift")` one more, `GearKit.level` / `bought` read. So does `tools/clip.gd`'s
  `with=`; `mode=machines card=belt money=6000` shows the menu.
