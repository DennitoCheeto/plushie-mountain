# Menus, skill tree and balance (#48)

- **What is bought:** `Upgrades` (src/shop) holds hires and vehicles (`Item`: hires, carts, trucks, diggers and their levels; [vehicles.md](vehicles.md)) and a
  `SkillTree` (src/tree); the machines of the pit are `Machines` ([machines.md](machines.md)). Gremlins and the hands only read `Upgrades` (`gear`): `tool_level()`,
  `helmet_level()`, `carry()`, `walk_factor()`, `press_factor()`, `fist_radius()` and so on. `changed` fires on
  every purchase.
- **The tree is data:** `data/skill_tree.tres` is a `TreeRules` with one `SkillNode` per node: `id`, `branch`,
  `era`, `cell` (its place in its area, see "The map"), `needs` (opens once any of them is bought), `prices` (one per
  level), `effect` and `values` (the whole value at each level). Effects in `SkillNode.FACTORS` multiply, those
  in `BONUSES` add up. A new effect needs a getter in `Upgrades` and someone who reads it.
- `SkillTree.era()` is `1 + bonus("era")` (built levels only, see [base.md](base.md)). A node
  with a higher `era` stays closed until then; so do carts (`ShopRules.cart_era`).
- `test_skill_tree` checks the data: known branch and effect, a value per level, every factor level at least
  ×1.25 (no small upgrades), five branches out of the camp.
- **A new era is data:** a building node with `effect = era`, its `era_name` ("Garage") and nodes with the next
  `era`. `TreeRules.era_name()` / `eras()` read the names from there. **A new area** is a `TreeArea` in
  `TreeRules.areas` (id = the nodes' `branch`, title, icon, colour, side).
- **Room:** `Upgrades.room()` = `start_room` + the `room` bonus (More tents); hiring stops there.
- **Old saves:** `Upgrades.load_save` turns spec 03's TOOL, HELMET and FIST levels into the nodes that
  replaced them (`OLD_ITEMS`); saved carts stay.
- **Menus:** `Menus` (src/menus) is the bar along the bottom plus one window with three pages; one page at a
  time, the game keeps running. It reads `stock` itself, so it is never stale when opened; `Main` refreshes
  it every 0.5 s and after every purchase. `TreeMap` drags with either mouse button and emits `chosen` for a
  click that did not drag. Esc closes a menu before it quits. While any page is open `Menus` is the front child
  of the `Hud` (`_fit_window`), so the "Next" line, the hints and the Foreman lie under it. The skill tree,
  Machines and the statues (`FULL_PAGES`) fill the screen, with the diamonds top left and the menu buttons and
  the X in the first row (#233); Crew is a window.
- **A wrapping label needs a width** (`custom_minimum_size.x`): without one it first asks for a letter a line,
  and its container grows past the screen (the statue window was 7540 pixels high).
- **"in 40 s":** `Income` counts diamonds per second over the last minute (`Main` feeds it in
  `_on_delivered` and ticks it in `_process`).
- **Balance check:** `Balance` (src/shop) models the economy and plays a player who always buys the
  cheapest next thing. Since #95 it knows the quarry (stages, bottlenecks, the faces moving back): see
  [pit.md](pit.md) "Balance". `test_balance` fails if the ramp of spec 06 §6 is missed, era 1 does not fit
  8-20 minutes, era 2 (workshop to factory) 15-40, or era 3 (bought out, crew of 200) 20-90. What a whole play
  has to keep to is in `test_balance_targets`, which prints the whole timeline: [pit.md](pit.md) "Targets".
  `test_09_road` checks that the model's round trip (58 s) matches a real hauler (56 s).
  Hires grow by `smasher_growth` (1.24) and `hauler_growth` (1.08): buying the cheapest then ends at about three
  haulers per smasher (#145). Bears and golems have their own growth. No era raises them (#214); the room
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

# The map of the tree (#151, spec 08 §6)

- **Places come from the data** (`TreeLayout`, src/tree, pure logic). A node only has a `cell` in its area: left
  and right of the base x steps outwards and y steps down, in the middle area x steps right and y steps **up**; halves
  are fine. Each area gets a patch as big as its nodes need. The patches stand in three columns (`TreeArea.side` -1,
  0, 1), each as wide as its widest area, all columns equally high. So a patch that grows pushes the others apart:
  they cannot overlap. The camp is at (0, 0).
- **One step** (`TreeLayout.CELL`, 240 x 204) is just enough at the furthest zoom for a ring, a name in two rows and a
  price. A big step needs about 1.1-1.25 steps above and below it. `test_56_new_tree` fails when two nodes overlap.
- **The furthest zoom is worked out**: the first of `ZOOMS` at which no two `room_of` rects overlap (2/3 today, with
  the whole tree on the screen). A tree that is too tight simply zooms out less. Text stays one size at every zoom;
  names break at `NAME_WIDTH`. The line under the price (era, wait) shows from zoom 1 on.
- **Room today** (#152): a new node in a side area needs x <= 4 and one of the rows 0-2, and the base cannot grow above
  its 4.75, or the whole tree no longer fits on the screen (`test_56_new_tree`).
- **Layers** (`TreeDrawing`): the art is drawn in map units, a canvas per area, again only when `SkillTree.revision`
  or `TreeMap.opening` changes; a drag moves it and a zoom scales it. Every node has its own little canvases for its
  words (`NodeWords`), which a zoom only moves. Rings, popping nodes, signs and the box are drawn every frame. Before,
  all of it was drawn every frame: [speed.md](speed.md) "The skill tree".
- **Lines** only go between nodes of one area. What opens from another area has none; its box says "first buy ...".
- **Signs** (`sign_rect`) sit in the middle of the top of their patch and are pushed into view, never off the patch.
  The buttons in the first row (`Menus.area_buttons`) jump: the whole patch, as big as fits. They show only while
  the whole tree does not fit at the furthest zoom (`TreeMap.fits_on_screen`, #176); today it fits, so they are hidden.
- **NEW:** `SkillTree.fresh` holds the nodes that opened (a purchase, or an era's building that stands) and were not
  looked at: the mouse on it, or buying it, takes it off (`look_at`). Saved as `"tree_new"` in `"upgrades"`. Loading and
  `set_level` open nothing. The button shows "2 NEW". `TreeMap.opening` plays the line and the pop (`popped`: sound); it
  only runs while the tree is looked at, so an era that opened meanwhile plays when the tree is opened.
- **The box** (`TreeBox`, #120): title and level, the hint, "Now:" and "Next:" from `NodeText` (src/tree, one phrase per
  effect: a new effect needs one), builders, the price and what stops it, and a milestone's list of what it opens. It
  sits right of `node_rect`, or left when there is more room, so it never covers the node.
- **The Foreman in the tree** is a second `Mascot` (`Menus.tree_foreman`) that shares the first one's `ForemanTalk`:
  the moment `tree` is explained the first time the tree is opened, and again with "?" (also when he is switched off).
- **Growing it:** `tests/full_tree.gd` makes a tree with 40 nodes in every area and an era 4, only from data. The tests and
  the speed check (`tools/bench.gd ... tree=1 treefill=40`) use it. Pictures: `tools/clip.gd -- mode=tree` with `area=`,
  `buy=`, `hover=`, `foreman=1`.

## Small rules (#176, spec 08b §7)

- **The wheel never zooms the world while a menu is open** (`Main._on_mouse_button`): a scrolling list passes the
  wheel on at its top or bottom end, and `_unhandled_input` used to zoom then.
- **"Affordable now" only when it can be paid this moment** (`Income.wait_words(0)`): diamonds come in lumps, so a
  price less than a second away at the average rate said "now" under a grey Buy button (the golem, D5).
- **Locked pictures:** `Picture.is_round` says whether a round machine picture was drawn (half dark when locked); the
  crew and the round pictures share names (`golem`), so the name alone made the locked golem half dark, with colour.

# The game menu and options (#203, spec 09 §6, §7)

- **`AppMenu`** (src/main, a `CanvasLayer` above the HUD) owns the "Menu" button, the `GameMenu` and the `Options`.
  `Main` sends Esc and F11 to it. Esc: out of a page, else close an open menu, else open the game menu; never quit.
- **`GameMenu`** only shows and reports (`changed`, `quit_asked`, `start_over_asked`); its root stops the mouse, and
  `Main` ignores the wheel and menu keys while it is open. The Foreman waits, the game runs on.
- **`Options`** is a `ConfigFile` beside the save (`options_path`, empty in tests unless set), so starting over keeps
  it. Without a file yet, shake and Foreman come from the save (`take_from_save`); saves no longer carry "settings".
- Buttons are the "plate" looks of `frames.png` (scrap metal, `plate_go` the green main one).

- **Title screen** (#205, `TitleScreen`, shown by `AppMenu`): the game runs behind it with the HUD hidden and the view
  at the mountain's foot; the player's own view is kept for saving (`view_to_save`). Only the game itself sets
  `Main.show_title` (tools and tests start right in the game); `Main.SKIP_TITLE` (a meta on `Engine`) carries
  "start over" past it; a static var on `Main` made the type check fail with "resources still in use at exit". A new
  game saves nothing while it sits on the title.

# Home (#234, spec 09 §5)

- `HomeView` (src/main) is the Home button and key H: the camp's fire in the middle of the view, a second press back
  to where the player was. Seen from far out it first comes in to 2 screen pixels per art pixel.

## Music (#248)

`Music` (`src/audio/music.gd`, a child of `AppMenu`) plays the six tunes in `src/audio/music/`. `AppMenu.music_place()`
says where the player is: title screen, an open page (Tree, Machines...), down in the pit, or the era (1-3; later
eras play era 3's tunes until they have their own). Under the game menu the music goes on as it was. Tunes loop
without a seam: keep them OGG, do not trim or convert. Their source is `tools/sound/raccoon_music.py`
(it needs Python and fluidsynth; the game does not).
