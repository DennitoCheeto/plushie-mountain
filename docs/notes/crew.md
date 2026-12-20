# The crew and the look

- `Gremlin` (src/crew) is the look and the bonk: a pixel-art picture picked by what it does (see
  [pixel.md](pixel.md)), a square dot far away. A job is a subclass that overrides `_act`, `_pixel_kind`
  and `_job_frame`. The glowing blob (gel shader, face, tool and helmet meshes, lights) is gone since #77.
- `Gremlin.look` (NEAR, FAR) is set by `Main` from the zoom: past the last pixel stop a worker is a dot.
- `Smasher`: walk, wind up, leap, strike, hop back. It aims at a row (`reach_rows`) and takes what is at the
  front of that row *when the mallet lands*, so falling things never leave it hitting air. It stands just in
  front of the lowest row's front, so it follows the mountain as that recedes or slides out.
- Numbers are in `data/crew_rules.tres`: about one hit every 1.2 s, 2 things each.
- Knocked-loose things go to `Debris`: they fly, bounce and stay lying until a hauler takes them.
- `Backdrop` is the sky; `Effects` the hit chips and dust rings, square palette pixels (`PixelDots`).
- Screen shake moves `Main.world`; the interface stays still.
- **Screen shake (#114, spec 07 choice 4A):** `ScreenShake` (src/look/screen_shake.gd) holds every kick size.
  The crew barely shakes it (`CREW_HIT`, `MEGA_HIT`, `BEAR_HIT`, `STEP`, `BONK`, less in a big crew:
  `kick_crowd` divides by the square root); your fist (`FIST`, `SHOCKWAVE`), a golem's stomp (`STOMP`), a
  heavy thing breaking (`HEAVY`), a big slide in view (`SLIDE`, once per slide: `Mountain.slid` fires when a
  wave moves `BIG_SLIDE_COLUMNS` columns, then not again until the mountain settled), the clock and a
  daredevil's blast (`full`) do. The settings' slider sets `strength` (0-1, steps of a quarter), saved as
  `"settings"`. `test_38` checks crew vs fist and golem, the slider and its saving.
- Measured on the product owner's PC with one smasher and the mouse held: 313 fps, worst frame 6 ms.
- **Top speeds (#119, spec 07 §7):** `ShopRules.walk_top` (2.2), `climb_top` (2.0) and `swing_top` (0.45, the
  shortest swing as a share of the bare one) are the fastest a raccoon may look, as factors of its bare speed.
  `Upgrades.walk_factor()` / `tool_time_factor()` and `Pit.climb_speed()` stop there; what the tree and the
  statues add past it goes into `_load_factor()` (walking and climbing: `carry()` grows, so the pile limit
  grows too) and `_hit_factor()` (swinging: `things_per_hit()` and the bears' `big_things()`). Builders run at
  most `walk_top` too (`Builder.speed()`). Only Lanterns, Paved road and the drill go past a top today; their
  hints say so. Without tops a fully upgraded hauler walked 1356 px/s; `test_43` and `test_pace` check them.
  Measuring a raccoon's speed in a test: use `position` (the world shakes), and `process_frame` comes
  before the crew moves (divide by the previous frame's time).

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
- **The wheelbarrow (#145, spec 08 §4, choice 1A):** every hauler pushes one from the start. A load is
  `(carry + cart_holds(cart level)) * factors` (`Upgrades.carry`): 12 things with the wheelbarrow, the
  carts replace it (`ShopRules.cart_extra_carry`, index 0 is the wheelbarrow). Baskets and pile
  pickers **multiply** the load (they used to add things), so a late upgrade counts as much as an early one. Back racks
  (effect `rack`, #152) add things to what a **smasher** carries when it helps out.
- **Loading takes `load_seconds` (39, #152), however big the load is**, thing by thing (`Carrier._fetch`,
  `is_loading`): a load twice as big brings home twice as much. With a time per thing, big loads hardly helped.
  A handcart takes 1.25 times as long, a wagon 1.66 (`ShopRules.cart_load_times`): they still load more a second.
- **Only the top of a load is in the scene** (`Carrier._most_shown`, #149): the rest of `_carried` waits outside it and is
  freed with the carrier. A late crew carries 20,000 things; moving them all halved the frame rate.
- A hauler fetches the thing that has lain longest, fills up and walks home (`home_x`, about three
  screens left of the mountain since #45: ~28 s one way). With nothing to fetch it waits at `wait_x`, at the
  foot of the mountain. Tests about hauling or buying swap in `Main.crew` with a short road before the scene
  enters the tree; `test_09_road` covers the long one (with `Engine.time_scale`). A bonk
  throws its load back into `Debris`.
- Each hauler claims the thing it walks to (`Debris.claim`, a meta on the drawing), so a crowd of haulers
  spreads out. A full or bonked hauler releases its claim; picking a thing up or throwing it clears it.
- **A pile is a heap (#145):** the ground is split into 24 px spots. The first `FLAT` (2) things of a spot lie
  on the ground, each one after them is drawn `RISE` (16) higher, up to the 16 oldest; the rest is hidden
  underneath. Only the drawing is raised (`_place`): the thing itself lies on the floor, where haulers look.
  What comes down lands on the heap (`heap_height`). Flying and shown lying things
  are drawn in `ThingBatch`es (their nodes stay hidden); `Debris.is_shown` tells which are drawn.
- **A hit** knocks loose `things_per_hit` (1) times the factors of Harder hits, Chunk hits and Jackhammers;
  `Smasher.roll` makes 1.3 one or two things, 1.3 on average.

## Gear (#28, menus and tree since #48: [menus.md](menus.md))

- `Upgrades` (src/shop) says what everything bought does (`bonk_factor`, `tool_time_factor`,
  `things_per_hit`, `carry`, `walk_factor`, `pull_factor`, `fist_radius`, ...). Base numbers stay in
  `crew_rules.tres`.
- Every gremlin holds the same `Upgrades` as `gear` and redraws its helmet, tool or cart itself when the
  level changes, so hires made later get the current gear for free.
- `Main.buy` hires a gremlin at the tent door; `Main.buy_node` buys a tree level and the crew flashes.
- Spending diamonds never touches `Stock.arrived`, so the percentage still only goes up.
- Tools: level 0 is the little mallet, then big mallet, pickaxe, drill. Better tools crack heavy things faster
  ([mountain.md](mountain.md)).
- **The fist hits an area (#93, spec 06 §9; #181, spec 08b §5).** `Mountain.aim(pointer, radius)` picks what shakes
  first: the nearest big thing in the circle, else the thing under the pointer, else the nearest one. After one pull
  (`pull_seconds`) the punch lands: the shaking thing comes off (a heavy one stays and shakes on) and
  `Mountain.loosen(pointer, ...)` takes the rest, nearest the pointer first, `fist_most` in all. A quick click still
  lands its punch (a press while one is on its way only keeps the fist going); holding punches again and again.
  - A punch gets at what touches the air **and the thing behind it** (`MountainGrid.is_in_fist_reach`); the crew
    still takes only what touches the air.
  - `Hands.cracks()`: `hand_cracks` (2) plus one for every fist level bought; the top fist breaks a big thing in 3.
  - Nothing reachable in the circle: `buried` when anything lies in it (`Mountain.has_any`), else `puffed` (a small
    dust ring, `Main.PUFF_SIZE`). Held over nothing, the circle is looked through again every `LOOK_AGAIN` s.
  - Bare hands already have a circle (`hand_radius` in `shop_rules.tres`); how many a punch takes is
    `ShopRules.fist_most`, by how many fist and shockwave levels are bought. The ring shows the circle in world size;
    its line keeps its width on screen (`Hands.zoom`), so it works at any zoom.
  - Trap: a thing that gets buried while it shakes must not be thrown, or it comes home twice
    (`Hands._still_there`, and `_pop` checks `Mountain.remove`).
- **The fist grabs (#181, choice 2A).** There is no more "Let the haulers catch up". With the pointer on a pile
  (`Debris.is_pile_at`) that is big (`CrewRules.help_from`, what the crew calls big too) the hand closes (an orange
  ring) and throws a handful: `grab_times` (1.5) as many things as a punch takes, in `grab_pull` (6) times as long, for
  the same stamina per second. A small pile is grabbed only when nothing in the circle can be punched.
  - Where to (`Hands._throw_x`): the nearest of the running belts and the lift stop with room on that level, or
    straight into the press from at most `throw_home_reach` (1,200) away. Nowhere: `NOWHERE_NOTE`, three times a game.
  - In the air it is a `Debris.Handful` (`toss`): still a loose thing (counted, saved where it lay), but in no pile, and
    nobody is bonked by it. When all have landed, `Hands._on_landed` hands them to the press, the lift stop or the
    belt; if that is full or gone by then, they lie around again.
  - It counts as carried by "Your fist" on the Work page (`Hands.threw`).
- **Two Quake fists (#181):** `small_quake` ("Quake fist", era 2) and `quake_fist` ("Mega quake", era 3). Together
  they are worth what the one node was; an old save with `quake_fist` gets the first as well (`Upgrades.load_save`).
- **Stamina (#146, spec 08 §4):** `Stamina` (src/mountain, `Hands.stamina`) is a share from 0 to 1: full punches
  spend it (`stamina_seconds`, 6), a fist that does nothing gets it back (`rest_seconds`, 12; #181, the PO: "there is like no downtime"). With less than one
  punch left the next one is weak: `tired_pull` (6) times as long, `tired_share` (0.5) of the things, no shockwave
  ring. Nodes: Deep breath and Iron arms (effect `stamina`), Second wind and Power naps (`rest`). `StaminaBar` under the pointer
  shows only while the fist is busy or not rested; the note "Your fist is tired" comes three times a game at most.
  - Trap: resting starts only after `Stamina.PAUSE` (0.3 s). The thing aimed at often slides away, and the single
    idle frames between two punches gave a fist held down most of its strength back.
  - Trap: a punch whose thing slid away goes on with the next thing (`Hands._kept`), else a tired fist's slow
    punches hardly ever landed late in the game.
  - A new fist or shockwave level needs one more number in `fist_most` (`test_upgrades` counts them), and the
    `fist` target ([pit.md](pit.md) "Targets") says whether it is still worth about 10 smashers.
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
- `Golem` (green) is its own job: see "Golems" below. It wears no bought helmet (`wears_helmet`) and lays its
  smoke and shut eyes over its picture (`_dress_picture`). It is never in `bonks.gremlins` and `can_be_bonked`
  is false. `Main.everyone()` is every hired gremlin, golems included (for cheers).
- New golems come out of the factory door (`Camp.FACTORY_X`) with a puff; others out of the tent.
- Saved as `"bigs"` and `"golems"` (x and spread each), `"golem_levels"` and `"golem_loads"`.
- Their hits and stomps shake the screen (`ScreenShake.BEAR_HIT` barely, `STOMP` really; less in a crowd) and play a deep
  `Sounds.THUD`.

## Golems: down the shaft, whole walls, bundles (#147, spec 08 §4)

- `Golem` is a `Carrier` with four states: WALK, STOMP, PACK, CARRY. `_find_job` picks, in this order: a stomp when the
  pile has room for half a piece (`ROOM_SHARE`) or a big thing is in it; packing the pile; a small stomp into
  what room is left; carrying a bundle away itself. So it stands still only when nothing lies there and
  nothing can come down. It looks again after every stomp, and every `LOOK_AGAIN` with nothing to do.
- **A stomp** brings down `Mountain.wall_piece`: `stomp_rows` (10, as tall as the golem) from its level's floor up,
  `stomp_columns` deep (Rumbling stomps: deeper). Every big thing in it cracks first (`stomp_cracks`), then
  `Mountain.break_down` throws out as much as the pile has room for. The steep edge left behind slides after.
  Trap: a whole wall would bonk everyone at the face, so `_let_go` marks its things `Bonks.SPENT`.
- **Bundles** (`Bundles`, src/look, held by `Debris`): `pack_stamps` (4) stomps on the pile in `pack_seconds` (10, Packing
  drill: fewer; #152) make one hauler's load of it (`Debris.pack`, within `pack_reach`). The things stay loose things: they count for the pile's limit, the save and the Work
  page; they only leave the lists haulers load from thing by thing. `Debris.claim` offers bundles first, a hauler takes one
  without loading time (`Carrier._take_bundle`), a smasher only its paws full, trucks take out of them last.
  Finds and things a hauler is on its way to are never packed. Saved as `"packs"` in `"loose"` (a bundle number
  per thing, -1 without).
- **The way:** too big for ladders and lift, it jumps down the shaft (and up it) and `landed` shakes the ground. In
  a late game the face is 16,000 px from the shaft: at first golems walked most of the time and stomped
  hardly at all. So without a load it bounds over long ways (`LONG_WAY`, `golem_bound_factor` 4 times its pace),
  and it stays on a level for `STAYS_SECONDS` (60) unless it finds nothing to do there (`can_move`).
- **Where:** `Foreman.spread_golems` sends it to the level where it finds the most (`work_on`: what a stomp would bring
  down, and what lies there unpacked), shared with those already there, and only for `GOLEM_STAYS` (2) times as
  much. A golem counts as one smasher when haulers are spread. It cannot be pinned.
- **Worth its price:** target `golem` ([pit.md](pit.md) "Targets"). It was worth 0.28 of its price; now 1,200 diamonds
  (was 3,000) and pieces 10 columns deep.
- Trap: choosing the golems' level asks for ten rows' faces on every level, and each slide made the grid forget all of
  them: a hiccup of 30 ms every 4 s. A slide now corrects only the rows it touched (`MountainGrid.settle_step`),
  which made the whole crew faster ([speed.md](speed.md)).
- `test_52_golems`, `test_41_golems_and_diggers`. Clip: `tools/clip.gd -- mode=crew golems=3 follow=shaft
  with=big_mallet,level_1,level_2,workshop,factory,ladders ...`.

## Cheering (#31)

- `Gremlin.cheer(seconds)`: any gremlin (golems and builders too) drops its job and jumps for joy
  (`CHEER_JUMP`, `CHEER_SPEED`, shouting face, tool up); `_act` is not called meanwhile, so the job simply
  goes on afterwards. A bonk still interrupts it. Used when the grandfather clock comes down.

## Piles: a full face stops digging (#116, spec 07 §5, choice 1A)

- **The pile of a face** is `Debris.loose_on(level)`: what lies on that level plus what still flies to it
  (`_flying_to`, counted at `throw`, taken off on landing or `pick`), so a crowd of smashers never
  overshoots while its things are in the air.
- **The limit** is `Smasher.pile_limit_of(crew, gear)`: `CrewRules.pile_limit` (60) plus
  `pile_per_carry` (8) for every thing a hauler carries more than with its first wheelbarrow, but at most
  `piles_most` (3000) shared by the open levels: together always well under `MountainRules.most_loose` (5000),
  so the crew's work is never pressed and paid before somebody carried it (#145).
- **`Carrier`** (src/crew/carrier.gd) is the carrying moved out of `Hauler`: the load in its paws,
  `_haul` (claim, fetch, then the lift stop, a nearer belt end or home), `_hold_load`, the bonk that
  throws the load, `delivered`. `Hauler` adds the cart and waiting; `Smasher` (and so the bear) extends
  it too. A carrier without `debris` (tests that build a smasher alone) never carries.
- **A smasher at its spot** looks every `LOOK_AGAIN`: with the face full (`is_face_full`) it hits a big
  (heavy) thing in reach (`big_in_row`, `big_only`: that hit cracks it and takes only it once it broke,
  past the limit, so big things never block a full face), else claims a thing and goes into `State.CARRY`: one
  load (a part of a hauler's, "The crew balances itself" below), walking `smasher_carry_pace` (0.8) as fast as a hauler
  (a bear also its own `big_walk_factor`), then back to its spot to look again. A hit never knocks
  loose more than the room left (`pile_room`), so the pile stops at the limit exactly. With every
  thing there claimed by haulers it waits a moment (that soon frees up). A smasher loaded from a save
  takes its load away first.
- A sheet without carry pictures (the bear) walks with its walk while carrying (`Gremlin._show_frame`).
- **Not all at once (#145):** one smasher leaves to carry every `helper_seconds` (4) per level
  (`Debris.lets_help`), and it walks back at the pace it carries. Before, all of them left together and
  strolled back while the haulers emptied the pile: at minute 40 they swung less than half the time.
- **A smasher only helps near its face (#145):** it does not leave while the belt or lift stop it would use is full
  (`Carrier.is_way_free`), and waits there if it fills up on the way (`_goes_past`; haulers go on by foot). Else
  full belts sent the smashers of a late save all the way home: 1 in 20 was swinging. While it waits there it does
  not count as idle (the guide would send it to a level where it waits just the same).
- **No sign (#145):** the heap itself shows a full pile, and the flow bar's red link says what is missing
  (`Guide.limit_words`). The "PILE FULL" board is gone.
- Golems bring down at most the room left on their level (`Golem.pile_room`), then pack the pile ("Golems" above).
- The catapult waits too while the ground's pile is full (`Catapult.has_room`, #145).
- Not limited: your fist (always yours to use, but it gets tired: "Stamina" above).
- `test_40_piles`: the pile stops at the limit, the flow bar says so and the smasher carries home, a smasher
  breaks big things first, one more hauler raises the carry number and shrinks a big pile, piles and
  smasher loads survive save and reload.

## The crew balances itself (#179, spec 08b §4)

- **Smashers and bears carry earlier:** not only at a full face (`_at_full_face`) but from `CrewRules.help_from` (0.5)
  of the limit on (`Smasher.is_pile_big`, `_sees_to_pile`), one every `helper_seconds` per level as before, and
  only while the belt or stop takes loads (`is_way_free`). Their load is `helper_load` (0.25) of a hauler's, cart
  and all, plus the back rack (`Upgrades.carry(bare, help)`), so baskets and carts help them too.
- **Haulers dig with bare paws:** with nothing to claim a hauler goes into `Hauler.State.DIG`: up to the face
  (`Smasher.foot_x`, each a little further back, `spread`), the cart parked behind it, one swipe as often as a smasher
  swings, worth `paw_share` (0.35) of a smasher's hit (`_paw_things`). It uses the WORK pictures. After each swipe it
  looks: half a load lying there (or a full pile) sends it back to carrying (`_is_worth_loading`), so it does not
  run off for each single thing; after `DIG_MOST` (25 s) it fetches whatever lies there, so a lone find never stays. A hauler built without `mountain` (tests) waits as before.
- Golems help as before: they pack the piles into bundles ("Golems" above).
- **A test that needs an idle hauler** sets `hauler.mountain = null`, and one that needs smashers to keep digging
  beside a big pile raises `help_from` to 1 on a copy of the rules.
- The model: `Balance.haul_rate` lets so many smashers carry that the rest digs just what is carried, and the
  haulers with nothing to carry dig (`_paw_rate`). More tools and more hires of any kind raise it (`test_balance_targets`).
- The Work page lists side jobs only once somebody did one (`WorkLog.is_side_job`).
- `test_59_crew_balances` covers all of it in the real game.

## Crew control: send away
 (#123, spec 07 §10, choice 3A); level pins removed (#176, spec 08b §7)

- `CrewControl` (src/main/crew_control.gd) does it for `Main` (kept out of main.gd, which is near the
  linter's 1000 lines) and listens to the menus' `sent_away`.
- **Send away:** the Crew card's "- Send one away · +N" button. `Upgrades.send_away` lowers the hire level
  by one (the room is free, hiring again costs the same) and gives back `send_away_share` (0.5,
  `shop_rules.tres`) of what the last one cost now (`_hire_price(item, level - 1)`), via `Stock.give_back`
  (never touches `arrived`). The first smasher and hauler always stay (the button is greyed out). Who goes:
  the last hired. It leaves the crew lists and `bonks.gremlins` at once, lets go of its load
  (`Gremlin.send_away` sets `leaving` first, then calls `_was_bonked`, also when it lies bonked, so a
  hauler's kept load is not taken along: nothing is lost), waves (`Anim.WAVE`, `LEAVE_WAVE_SECONDS`), goes
  up to the ground (`_travel(0)`, a bear by lift) and walks left past the end of the world (`LEAVE_PAST`),
  where it frees itself.
- **Pins are gone** (#176, PO: "kinda confusing and doesn't add value"): no `CrewPins`, `PinTable`,
  `Gremlin.pinned` or Depths tab; `Foreman.spread` spreads everyone by `_spread_by`. A save's old `"pins"`
  is ignored and not written again.
- **The Crew menu** has the tabs Hire (the cards) and Work (below). A hint at a crew card opens Hire.
- **A bonked hauler keeps its load** (#176): it is in the wheelbarrow, which stays standing
  (`Carrier._keeps_load`, true for a hauler unless `leaving`); the load is hidden while it tumbles. Smashers,
  bears and golems still drop what they carry.
- Test trap: GUT's output panel covers part of the screen in a test run, so a pushed click on the tab
  buttons lands on it; `test_47` presses those buttons (after checking they show and are enabled).
- `test_47_crew_control` (send away, old pins dropped on load), `test_57_small_things` (the kept load).

## The Work page: who did what (#144, spec 08 §4)

- `WorkLog` (src/crew/work_log.gd, pure counting, `Main.work`) has two lists, LOOSE and CARRIED, with a total
  per kind (`LOOSE_KINDS`, `CARRIED_KINDS`: order and names on the page). It listens by itself:
  `watch_worker` (called in `Main._place` for every gremlin: `knocked`, `Carrier.dropped_off`), `watch_rest`
  (`Hands.pulled`, `Hands.threw`, `Finds.dug_out`, `Fleet.knocked`, `Fleet.dropped_off`), and `tick` takes over the machines'
  own counters (`Lifts.lifted`, `Belts.brought`, `brought_along`, `pumped`), which start at 0 with every game.
- **Knocked loose** adds up to `MountainGrid.removed_count` at every moment (a find clicked out of the mountain is
  the fist's). A new way to take things out of the mountain must report here; `test_49` checks the sum.
- **Carried** counts a thing where somebody sets it down at the end of their stretch, so one thing may count for a
  hauler, a lift and a belt: that list has no sum. A load dropped by a bonk counts for nobody.
- The last minute comes from a copy of the totals each second (game time); it starts again with the game. "each" is
  the last minute per head; the best is marked once two kinds have worked.
- Saved as `"work"`; missing (older saves) = counting starts now.
- `WorkTable` (src/menus) draws it, `CrewControl.how_many` says how many there are of each (a lift or belt counts
  once it runs). New kind of worker or machine: add it to the `WorkLog` lists, report its work, add it to `how_many`.
