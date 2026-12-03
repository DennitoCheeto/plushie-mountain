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
- **Drawing:** `BuildSite` (src/home) is one building: a list of flat pieces per kind (tent, hut,
  workshop, table), drawn bottom up; while being built it shows `share` of its pieces in scaffolding.
  `Camp.sync(tree)` makes one site per bought level at its spot (`Camp.SPOTS`: kind, x, apart, scale)
  and sets each share from `SkillTree.progress`. A new piece puffs; a finished one puffs and lights up.
  The main tent is a `BuildSite` too. Unknown ids in `SPOTS` (era 3 later) need a kind in `BuildSite`.
- **Base layout** (from the doorstep): gremlin flats from -1800 leftwards, factory -1440, junk furnace
  -1120, workshop -840, sorting table -600, tent -420, fire -250, press -70, woodpile 190, extra tents
  from 340, bunk huts from 880 (240 apart), lanterns from 1500, shrine garden from 2060 along the road.
  `Camp.WEST_X` is the left end; `Main.world_rect` starts there. Builders stroll from `STROLL_WEST`.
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