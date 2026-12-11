# The base: buildings, builders and eras (#49)

- **Buildings are tree nodes** with `build_seconds > 0` (`SkillNode.is_building()`): More tents, the
  workshop, Bunk huts, Sorting table. Buying one raises its level at once (price, neighbours open), but
  it only **works once it stands**: `SkillTree.built(id)` = bought levels minus `unbuilt(id)`, and
  `factor`, `bonus` and `levels_of` only count built levels. So the room of a tent and the era of the
  workshop arrive when the builders finish.
- `SkillTree` keeps the jobs (oldest first). `tick(delta)` works on all of them side by side, divided by
  the `build` factor (Quick builders); a finished level emits `finished(id)` (and `Upgrades.changed`).
  `Main._process` ticks it; `Balance.play` ticks it too, and notes `finished_at`.
- **Era:** `SkillTree.era()` = 1 + the built `era` bonus. The workshop is the era-2 building, the factory
  (an era-2 node after Quick builders) the era-3 one. Every node of a tier has its `era` and hangs on a
  node of the tier before in its branch, so the tier opens everywhere at once when the building stands.
  Carts and big gremlins open with the workshop, golems with the factory (#51).
- **Saving:** `Upgrades.to_save()` has `"building"`: `[id, seconds of work left]` per job
  (`SkillTree.jobs_to_save` / `load_jobs`, loaded after the levels). A save without it stands complete.
- **Drawing** (spec 05 §6, #75; see [pixel.md](pixel.md) "The base"): `BuildSite` (src/home) is one
  building, a sprite of its junk kind (`PixelArt.BUILDINGS`: den, den_small, bunks, garage, sorting,
  factory, fridge_tower, boiler, fair). `shown()` is its build step: 0 bare scaffolding, 1-3 a quarter,
  half, three quarters (`floor(share * 4)`), 4 done; each new step emits `piece_added` (a puff).
  Standing, it plays its animation. Never scaled. `Camp.sync(tree)` makes one site per bought level at
  its spot (`Camp.SPOTS`: tree id, kind, x, apart) and sets each share from `SkillTree.progress`. The
  main den is a `BuildSite` too. The fair (`gremlin_fair`) is no building job: it stands once bought.
- **Base layout** (from the doorstep, world units, multiples of 4): fridge towers from -1880 leftwards (168
  apart), fair -1692, factory -1440, boiler -1120, garage -840, sorting table -600, den -420, drum fire
  -252, press -72, woodpile 192, small dens from 360 (168 apart), bunks from 880 (240 apart), the
  museum at 2060 with its two rows of statues right of it up to 3116 (`Shrine.GARDEN_END`, #121), string
  lights from 3212. `Camp.WEST_X` is the left end;
  `Main.world_rect` starts there. Builders stroll from `STROLL_WEST`. `test_25_base_look` checks
  that nothing overlaps.
- **Builders** (`Builder`, src/crew, pink): `ShopRules.builders` per era (3, 5, 7). Not hired, no
  room, not in `bonks.gremlins` (never bonked). `Main._send_builders` spreads them over the sites being
  built each frame (`site_x`); they run there with a plank and hammer (`hammered` makes sparks and a
  knock). With nothing to build (`site_x` NAN) each has a little life: stroll, sit by the fire, wave,
  carry a plank from the woodpile (`Builder.Life`). The building's progress does not wait for them.
- **Menus:** the Crew page says "The builders are making room for 8 more" while tents or huts go up
  (`Upgrades.room(true)` counts them). A node being built has a pink ring filling up on the tree map;
  era-2 silhouettes say "era 2", and hovering one says "opens in era 2: Workshop".
- Balance (#51): the workshop stands after ~15 min, the factory after ~34 min, era 3 (crew of 200) is
  bought out after ~71 min; longest wait the factory (151 s). Trucks and diggers (#52) come on top.