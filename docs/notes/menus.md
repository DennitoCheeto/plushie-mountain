# Menus, skill tree and balance (#48)

- **What is bought:** `Upgrades` (src/shop) holds hires and vehicles (`Item`: hires, carts, trucks, diggers and their levels; [vehicles.md](vehicles.md)) and a
  `SkillTree` (src/tree); the machines of the pit are `Machines` ([machines.md](machines.md)). Gremlins and the hands only read `Upgrades` (`gear`): `tool_level()`,
  `helmet_level()`, `carry()`, `walk_factor()`, `press_factor()`, `fist_radius()` and so on. `changed` fires on
  every purchase.
- **The tree is data:** `data/skill_tree.tres` is a `TreeRules` with one `SkillNode` per node: `id`, `branch`,
  `era`, `spot` (map position, the camp at 0,0), `needs` (opens once any of them is bought), `prices` (one per
  level), `effect` and `values` (the whole value at each level). Effects in `SkillNode.FACTORS` multiply, those
  in `BONUSES` add up. A new effect needs a getter in `Upgrades` and someone who reads it.
- `SkillTree.era()` is `1 + bonus("era")` (built levels only, see [base.md](base.md)). A node
  with a higher `era` stays closed until then; so do carts (`ShopRules.cart_era`).
- `test_skill_tree` checks the data: known branch and effect, a value per level, every factor level at least
  ×1.25 (no small upgrades), five branches out of the camp.
- **Room:** `Upgrades.room()` = `start_room` + the `room` bonus (More tents); hiring stops there.
- **Old saves:** `Upgrades.load_save` turns spec 03's TOOL, HELMET and FIST levels into the nodes that
  replaced them (`OLD_ITEMS`); saved carts stay.
- **Menus:** `Menus` (src/menus) is the bar along the bottom plus one window with three pages; one page at a
  time, the game keeps running. It reads `stock` itself, so it is never stale when opened; `Main` refreshes
  it every 0.5 s and after every purchase. `TreeMap` draws the tree itself (`_draw`), drags with either mouse
  button, and emits `chosen` for a click that did not drag. Esc closes a menu before it quits.
- **"in 40 s":** `Income` counts diamonds per second over the last minute (`Main` feeds it in
  `_on_delivered` and ticks it in `_process`).
- **Balance check:** `Balance` (src/shop) models the economy and plays a player who always buys the
  cheapest next thing. Since #95 it knows the quarry (stages, bottlenecks, the faces moving back): see
  [pit.md](pit.md) "Balance". `test_balance` fails if the ramp of spec 06 §6 is missed, era 1 does not fit
  8-20 minutes, era 2 (workshop to factory) 15-40, or era 3 (bought out, crew of 200) 20-90. What a whole play
  has to keep to is in `test_balance_targets`, which prints the whole timeline: [pit.md](pit.md) "Targets".
  `test_09_road` checks that the model's round trip (58 s) matches a real hauler (56 s).
  Hires grow by `smasher_growth` (1.24) and `hauler_growth` (1.08): buying the cheapest then ends at about three
  haulers per smasher (#145). Bears and golems have their own growth. All grow by `hire_era_factors` per era; the room
  (tents, huts, flats) is what caps the crew.
- **Era prices (#119, spec 07 §7):** `SkillTree.price()` is the data price times
  `TreeRules.era_price_factor(era now) / era_price_factor(the node's era)` (`era_price_factors` 1, 1.5, 2):
  a node left over from an earlier era costs more later, like hires. A data price is what it costs in the
  node's own era: the era 2 levels meant for era 3 (3rd belt, 3rd Faster belts, Bigger platform) are listed
  lower and cost a third more there.
- **Pace rules in the balance check (#119):** from the workshop on, at most 3 tree nodes may cost 30 s of
  income or less at once (`Balance._cheap_nodes`, each purchase's `"cheap"`): the cheapest-first player
  never saves, so this is how "5-10 nodes at once" shows. And the crew without the fist: digging is never
  the limit, and from 30 minutes on the crew knocks loose at least 75 % even next to a fist held down
  all the time (`_tired_rate`, `crew_share`). The purchase log prints the cheap nodes after each purchase.
- **Visible changes:** mega hits (`Smasher.mega_hit`) take from three rows and shake the screen; the
  shockwave (`Hands.punched`) shows a ring; the camp draws a bigger press per level (`Camp.press_level`) and a
  small tent per More tents level (`Camp.tents`). `test_12_menus` buys every level of every node and checks
  that something the player sees changed each time.
- **Tree zoom and the text box (#120, spec 07 §8):** the wheel zooms `TreeMap` in stops (`ZOOMS`: a tree
  pixel is 1, 2, 3, 4 or 6 screen pixels, so the art stays crisp) around the mouse (`zoom_by`). Pictures,
  lines and the grid (`_grid()`) scale; the text stays one size. Names and prices show from zoom 1
  (`labels_shown`), level badges from 2/3. The node under the mouse gets a framed box (`box_rect`,
  `box_paragraphs`): title and level, the hint, "Now:" and "Next:" from `NodeText` (src/tree, one phrase
  per effect: a new effect needs one), builders, the price and what stops it, and a milestone's list of
  what it opens. The box sits right of `node_rect` (the node with its badge, name and price), or left
  when there is more room, so it never covers the node; `test_44_tree_zoom` checks every node at every
  zoom near every edge. The label under the map is only the help line now.
