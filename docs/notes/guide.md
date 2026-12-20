# Never stuck: idle workers, hints, the "Next" line (#92, spec 06 §7)

- **`Guide`** (src/guide/guide.gd, a Node that `Main` adds after the menus) looks every `LOOK_SECONDS`
  (0.5 s, game time). Numbers in `data/guide_rules.tres` (`GuideRules`). Nothing of it is saved.
- **Idle workers move on:** `Smasher.idle_for` counts the seconds it stood at its spot finding nothing
  (`_find_target` tries every row it reaches, a random one first, so one empty row never idles it). The
  guide calls `Foreman.move_idle` for smashers and for bears (bears only to levels a lift reaches): one
  idle for `idle_seconds` goes to the level with the most work for it (`Pit.work_at`) per worker already
  sent there. With nowhere better, it keeps waiting and keeps counting.
  The 4-second `Foreman.spread` never sends anyone to a level without work for it.
- **One voice (#179, spec 08b §4):** `NextStep.pick(gear, crowded)` is asked once a look and kept in `Guide.next_id`.
  The "Next" line, the red line under the flow bar and the hint box all name that one thing, with
  `NextStep.title` ("Machines > Depth belts"). Never let a hint work out its own advice.
- **Hints** (`Hints`, pure logic): a problem shows after it lasted `hint_seconds` without a break, goes
  the moment it is gone, and comes back only after lasting that long again. Only CROWDED is left (more
  smashers than `crowd_per_row` per workable row and the shaft has a level left this era): then `pick` says the
  shaft, so the other lines say it too. HAULING and BELT_FULL are gone: the crew and the machines see to it
  themselves.
- **Pointing:** `Menus.point_at` makes the card of `next_id` show a still arrow over its buy button
  while it can be paid for (`Card.pointed`, #141: cards never flash) or a node get a blinking
  gold ring (`TreeMap.blinking`), and opening the tree looks at the node. `HintBox` (top right, under the
  menu buttons) draws a bobbing pixel arrow up at the menu's button, hidden while that menu is open;
  clicking the box opens the menu.
- **The "Next" line** (`NextLine` under the counter, `NextStep`, pure logic): big steps are tree nodes
  and machine levels with `opens` (eras, depths, More ladders, the lift, belts, depth belts, the drill; #94 draws them
  bigger). The cheapest big step this era allows, not bought and not being built, is the goal; the line
  names it, or the open node on its way (`toward`: "on the way to Depth 1"). With none left, the cheapest
  node. Price, wait (`Income.wait_text`) and what it opens. Clicking it: `Menus.show_node` or `show_machine`.
- **Every hint names its place as it is written there** (#151): "Crew > Hauler", "Machines > Belt home", "Skill tree >
  The garage". `test_56_new_tree` compares the words with the menus' titles and the cards' names.
- Texts use only letters of the pixel font (`PixelFont.can_write`; `>` for arrows), checked in
  `test_guide`. Tests shorten `hint_seconds` on a copy of the rules (`test_31_never_stuck`); a level full
  of heavy things is made by swapping `mountain.grid.rules` for a copy with `heavy_per_mille = 1000`.

# The flow bar (#115, spec 07 §2.3, §8)

- **`FlowBar`** (src/guide/flow_bar.gd) sits centred under the counter; the "Next" line now sits under
  the bar (`Guide._show_next` passes the bar's rect). Five clickable boxes, Dig > Carry > Lift > Belt >
  Press, each "things a second"; a link not there yet (no lift standing, no belt running home) shows "-"
  in grey. The limit has the red `danger` frame, and a boxed red line under the bar says what the limit is, who
  helps there by itself, and what is next (`Guide.limit_words`: "Carrying is the limit: smashers help carry.
  Next: Machines > Belt home").
- **Measured, not modelled:** `Flow` (src/guide/flow.gd, pure logic) samples running totals every
  `Guide.LOOK_SECONDS` and gives the rate over the last `GuideRules.flow_seconds` (10). The totals:
  `Main.loosened` (every `_on_loose`: fist, crew, vehicles), `Debris.carried` (every `take` by haulers,
  trucks, diggers, except things marked `Debris.LIFTED`: what the lift tipped out without a belt home
  is picked up again on the ground, which is no new carrying), `Lifts.lifted` (tipped out at the top),
  `Belts.brought` (off the home belts at the press) and `Stock.arrived` (pressed, also the overflow
  pressing of spec 07 §4). None is saved: only differences count, so a loaded save starts at 0/s.
- **The limit** (`Flow.limit`): of the links in use, the one furthest along the chain with things
  waiting in front of it: piles at the faces (`Guide.is_piling_up`), at the
  lift stops (`lift_pile`, 80, all levels together), at a belt (`is_belt_full`, `belt_pile`). A jam
  further up only grows because of it. With nothing waiting, digging is the limit. The press presses
  at once, so it is never the limit; its box opens the tree at the bigger press.
- **Clicking** (`Guide.open_link`): dig and carry open the Crew menu, lift and belt their card in the Machines
  menu, the press its tree node.
- Since #116 a full face stops digging (see [crew.md](crew.md) "Piles"), so Dig and Carry move together
  and the faces' piles stay near their limit; Carry is red while a face is full.

# The Foreman (#122, spec 07 §9)

- **Two classes.** `ForemanTalk` (src/guide, pure logic): the moments, their lines and the `said`
  list. `Mascot` (src/ui, in the `Hud`, added before the menus): the old raccoon on the screen. The
  name `Foreman` was taken: that class spreads the crew over the levels.
- **Moments**, in the order he explains them when several are new at once (`Guide.happened`):
  `start` (three lines: punch, hire, haul home for diamonds), `era_N` for each era from 2 (the
  building's name and its `opens` words from the tree), `kind_*` when the first of a kind
  (`ForemanTalk.KINDS`: bear, cart, golem, truck, digger, catapult) is hired or bought, the machine
  levels of `ForemanTalk.MACHINES` once they stand (ladders, lift, crank belt, motor belt, level belts, junk
  pipe), `level_N` for each open level, `first_find` (`Finds.spawned > 0`) and `full_pile` (a face's
  pile is full now, `Guide.full_piles`). The guide hands the list to `Mascot.look` every look.
- **Once each:** a moment counts as said when its last line is clicked away, "Close" is pressed or he
  is switched off mid-way; a line nobody clicks goes on after `GuideRules.foreman_line_seconds` (9).
  Switched off (`talk.on`), everything that happens is marked said, so switching him back on does not
  bring a flood of old news.
- **On screen:** he walks in from the left (`WALK_SPEED`, the walk pictures by distance like the crew)
  to `STAND`, above the keys line, at `SCALE` 5 (bigger than the crew at zoom 1, so he reads as part
  of the screen, not the world). The bubble (`window` frame, his name, a "Close" button, "1 / 3 ·
  click for more") stands right of his head with a tail of squares. First line: he points; each line:
  mouth moves for `SPEAK_SECONDS`, then he blinks. After the last line he waves and walks off.
- **Never in the way:** while `blocked` (`Menus.is_open`) he and the bubble hide and the line's time
  stands still. The settings menu (bottom right), the menu buttons and the hint box are far from him;
  `test_46_foreman` checks his `covered()` rects against every visible button.
- The settings corner has "Foreman: on/off" (`SettingsCorner.foreman_changed` -> `Mascot.set_on`).
- Clip: `tools/clip.gd -- mode=foreman seconds=12` (the bottom left of the screen), `gif.js ... 2 5`.

# The payoff made visible (#180, spec 08b §3)

- **`Payoff`** (src/shop, pure logic) says what a purchase brought: the balance model (`Balance`) on the player's real
  `Upgrades` and `Growth`, before and after. **Worked out, not measured:** what comes home swings too much from second
  to second to see one raccoon in it. The first that is at least 0.05 counts: something opened (era, depth, room), things
  home, diamonds (the press), knocked loose, your fist; else the words of what it does. Machines grow by themselves, so
  what the crew brings counts even while a belt is still too small.
- **`PayoffFloats`** (src/main, a Node) listens to `Upgrades.item_bought`, the tree and the machines, and lets the words
  rise (`RisingWords`) from the card or node and from the place in the yard (`yard_at`). The yard's wait until the menu is
  closed. Two at one place within 0.8 s add up. A building says "The builders are on it" and shows its number once it
  stands. `_look` (about 1 ms) renews the "before" every 2 s. **Whatever changes the yard without being a purchase
  must call `_look`**, as sending away, statues and growing do, or the next number counts it too.
- **The rush** (`Growth.rush`): when a machine grew or got a new level and at least `rush_from` (40) things wait, belts,
  lifts and pipe run `rush_factor` (4) times as fast until nothing waits, `rush_seconds` (8) at most. Only movement uses
  `Growth.pace()`; signs, flow bar and balance model keep the usual speed. Not saved.
- **The income line:** `Income.line()`, a point per 10 s, ten minutes, drawn by `IncomeLine` on the Work page. Not
  saved: it starts afresh after loading. The Work page is nearly full (#181 made its rows closer for "Your fist").
