# The crew and the look

- `Gremlin` (src/crew) is only the look: glow, gel shader, squash spring, blinking face, tool in the hand.
  A job is a subclass that overrides `_act`, `_draw_tool_shape(pen)` and `_tool_look`. Face, helmet and tool
  of a blob are drawn with a `Pen` into meshes shared by every gremlin that looks the same; never draw them shape
  by shape on a canvas item (one draw call per shape, see [speed.md](speed.md)).
- `Gremlin.look` (NEAR, MIDDLE, FAR) is set by `Main` from the zoom: far out a gremlin is a dot of light.
- `Smasher`: walk, wind up, leap, strike, hop back. It aims at a row (`reach_rows`) and takes what is at the
  front of that row *when the mallet lands*, so falling things never leave it hitting air. It stands just in
  front of the lowest row's front, so it follows the mountain as that recedes or slides out.
- Numbers are in `data/crew_rules.tres`: about one hit every 1.2 s, 2 things each.
- Knocked-loose things go to `Debris`: they fly, bounce and stay lying until a hauler takes them.
- The night look of the mountain is in `felt.gdshader` (`night`, `fade`), so it covers the mountain, the held
  thing and debris at once. `Backdrop` is the sky; `Glow` makes the additive lights; `Effects` the sparks.
- Screen shake moves `Main.world`; the interface stays still.
- A big crew is dimmed together: `Main` sets each gremlin's `brightness` to `min(1, sqrt(9 / count))`.
  Each hit shakes the screen by `3.5 / sqrt(smashers)`, so twenty smashers don't shake it non-stop.
- Measured on the product owner's PC with one smasher and the mouse held: 313 fps, worst frame 6 ms.

## Bonks

- `Bonks` checks the things coming down (`Debris.falling`, `Mountain.falling`) against the heads below them
  (gremlins sorted into strips of the ground). Each thing gets one try (a meta flag on a loose drawing,
  `Mountain.spend` for the mountain), so the chance does not depend on the frame rate.
- The flight, stars and getting up live in `Gremlin`, so haulers get them for free; a job resets itself in
  `_got_up`. Helmets are crew-wide: `Bonks.chance()` and `daze_seconds()` multiply the base numbers by
  the helmet factors.
- Measured with one smasher and nobody at the mouse: 26 bonks in 5 minutes (headless, `--fixed-fps 60`).

## Hauling

- Every removed thing is in exactly one place: `Debris` (flying or lying), on a `Hauler`'s head, or counted
  in `Stock.arrived`. `test_06_hauling` checks that sum every frame. The percentage and the diamonds come from
  `Stock` only, never from `MountainGrid.removed_count`.
- A hauler fetches the thing that has lain longest, fills up to `carry` and walks home (`home_x`, about three
  screens left of the mountain since #45: ~28 s one way). With nothing to fetch it waits at `wait_x`, at the
  foot of the mountain. Tests about hauling or buying swap in `Main.crew` with a short road before the scene
  enters the tree; `test_09_road` covers the long one (with `Engine.time_scale`). A bonk
  throws its load back into `Debris`.
- Each hauler claims the thing it walks to (`Debris.claim`, a meta on the drawing), so a crowd of haulers
  spreads out. A full or bonked hauler releases its claim; picking a thing up or throwing it clears it.
- A big pile is cheap: the ground is split into 24 px spots and only the 4 oldest things per spot are drawn;
  the others are hidden underneath and show again when the top is carried off. Flying and shown lying things
  are drawn in `ThingBatch`es (their nodes stay hidden); `Debris.is_shown` tells which are drawn.
- Measured with one smasher and one hauler, nobody at the mouse, 90 s: 108 things loose, 93 home, 12 bonks.

## Gear (#28, menus and tree since #48: [menus.md](menus.md))

- `Upgrades` (src/shop) says what everything bought does (`bonk_factor`, `tool_time_factor`,
  `things_per_hit`, `carry`, `walk_factor`, `pull_factor`, `fist_radius`, ...). Base numbers stay in
  `crew_rules.tres`.
- Every gremlin holds the same `Upgrades` as `gear` and redraws its helmet, tool or cart itself when the
  level changes, so hires made later get the current gear for free.
- `Main.buy` hires a gremlin at the tent door; `Main.buy_node` buys a tree level and the crew flashes.
- Spending diamonds never touches `Stock.arrived`, so the percentage still only goes up.
- Tools: level 0 is the little mallet, then big mallet, pickaxe, drill. The drill breaks heavy things
  ([mountain.md](mountain.md)).
- The fist punches loose everything reachable within `fist_radius` of the popped thing, nearest first, at
  most `fist_most`. The ring around the pointer shows that reach in world size, with a line that keeps its
  width on screen (`Hands.zoom`); it works at any zoom, also on the far picture.
- Measured on the product owner's PC, windowed, 40 gremlins with every upgrade, ~17 s: 145 fps (the
  screen's limit), worst frame 6.9 ms. A pile of 2000 lying things: 133 fps.

## The camp and diamonds (#46)

- `Camp` (src/home) replaced the house: tent (new hires come out of it, `Camp.DOOR_X`), campfire and the
  junk press. Its position is the doorstep (`home_x`), where haulers tip their load into the press hopper.
- Every loose drawing carries the id of its kind (`Debris.KIND` meta, set in `Main._on_loose`), so a hauler
  reports `delivered(kinds)`. `CampRules.worth_of_load` turns that into diamonds; the worth of each kind is
  in `data/camp_rules.tres` (a test checks that every kind in `ThingBook.junk()` has one).
- `Camp.press(worth)` only shows it (shake, puff, at most 6 diamonds per load and 40 at once); the count is
  already in `Stock` by then.
- Big numbers on screen go through `Short.number` (1.2K, 34M), which rounds down.

## Big gremlins and junk golems (#51)

- Hired like smashers and haulers (`Upgrades.Item.BIG`, `GOLEM`; all in `Upgrades.HIRES`, each takes
  one room). Big gremlins open with the workshop (era 2), golems with the factory (era 3)
  (`ShopRules.big_gremlin_era`, `golem_era`). Prices and growth in `shop_rules.tres`; how they work in
  `crew_rules.tres` (`big_*`, `golem_*`, `stomp_*`).
- `BigGremlin` (purple) is a `Smasher` drawn `big_scale` times as big (the node's `scale`; `Gremlin.head`
  scales with it). It overrides `_plan_hit` (a chunk: `big_things` things from `big_chunk_rows` rows),
  `_pace`, `_walk_factor`, `_hit_from` and `_stand_back`. Taking the front of several rows drops what
  lay on them, so the slope starts sliding. Heavy hitters (Crew, era 2) add to the chunk.
- `Golem` (green) is its own job: walks to the foot of the mountain and stomps every `stomp_seconds`;
  `Mountain.loosen` takes what is reachable within `stomp_radius` of the foot, nearest first (the fist
  uses the same helper). It hides the blob face (`has_face`) and dresses itself (`_dress`: scrap, a tyre,
  a pot helmet, glowing eyes). It is never in `bonks.gremlins` and `can_be_bonked` is false.
  `Main.everyone()` is every hired gremlin, golems included (for cheers and the crowd's glow).
- New golems come out of the factory door (`Camp.FACTORY_X`) with a puff; others out of the tent.
- Saved as `"bigs"` and `"golems"` (x and spread each) in `Main.save_data()`.
- Their hits and stomps shake the screen (`Main.BIG_SHAKE`, less in a crowd of them) and play a deep
  `Sounds.THUD`.

## Cheering (#31)

- `Gremlin.cheer(seconds)`: any gremlin (golems and builders too) drops its job and jumps for joy
  (`CHEER_JUMP`, `CHEER_SPEED`, shouting face, tool up); `_act` is not called meanwhile, so the job simply
  goes on afterwards. A bonk still interrupts it. Used when the grandfather clock comes down.
