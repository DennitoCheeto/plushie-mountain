# Never stuck: idle workers, hints, the "Next" line (#92, spec 06 §7)

- **`Guide`** (src/guide/guide.gd, a Node that `Main` adds after the menus) looks every `LOOK_SECONDS`
  (0.5 s, game time). Numbers in `data/guide_rules.tres` (`GuideRules`). Nothing of it is saved.
- **Idle workers move on:** `Smasher.idle_for` counts the seconds it stood at its spot finding nothing
  (`_find_target` tries every row it reaches, a random one first, so one empty row never idles it). The
  guide calls `Foreman.move_idle` for smashers and for bears (bears only to levels a lift reaches): one
  idle for `idle_seconds` goes to the level with the most work for it (`Pit.work_at`) per worker already
  sent there. With nowhere better, it keeps waiting and keeps counting: that is how the heavy hint knows.
  The 4-second `Foreman.spread` never sends anyone to a level without work for it.
- **Hints** (`Hints`, pure logic): a problem shows after it lasted `hint_seconds` without a break, goes
  the moment it is gone, and comes back only after lasting that long again. One at a time, in
  `Hints.Problem` order: HEAVY (an idle smasher with heavy things in its rows; Crew > Bear, or the tree
  on the way to The garage before era 2), CROWDED (more smashers than `crowd_per_row` per workable row
  and a Level node left this era; points at the cheapest), HAULING (more lying around than
  `pile_per_hauler` per hauler and at least `pile_least`; Crew > Hauler), BELT_FULL (`belt_pile` things
  waiting at a belt; Faster belts, else a second belt).
- **Pointing:** `Guide.fix_of` gives the words, the menu page and the card (`Menus.CREW_ITEMS` key) or
  node. `Menus.point_at` makes that card blink (`Card.blinking`, modulate) or that node get a blinking
  gold ring (`TreeMap.blinking`), and opening the tree looks at the node. `HintBox` (top right, under the
  menu buttons) draws a bobbing pixel arrow up at the menu's button, hidden while that menu is open;
  clicking the box opens the menu.
- **The "Next" line** (`NextLine` under the counter, `NextStep`, pure logic): big steps are tree nodes
  with `SkillNode.opens` (eras, levels, More ladders, the lift, belts, level belts, the drill; #94 draws them
  bigger). The cheapest big step this era allows, not bought and not being built, is the goal; the line
  names it, or the open node on its way (`toward`: "on the way to Level 1"). With none left, the cheapest
  node. Price, wait (`Income.wait_text`) and what it opens. Clicking it: `Menus.show_node`.
- Texts use only letters of the pixel font (`PixelFont.can_write`; `>` for arrows), checked in
  `test_guide`. Tests shorten `hint_seconds` on a copy of the rules (`test_31_never_stuck`); a level full
  of heavy things is made by swapping `mountain.grid.rules` for a copy with `heavy_per_mille = 1000`.
