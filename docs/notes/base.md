# The base: buildings, builders and eras (#49)

- **Buildings are tree nodes** with `build_seconds > 0` (`SkillNode.is_building()`): More tents, the
  workshop, Bunk huts, Sorting table. Buying one raises its level at once (price, neighbours open), but
  it only **works once it stands**: `SkillTree.built(id)` = bought levels minus `unbuilt(id)`, and
  `factor`, `bonus` and `levels_of` only count built levels. So the room of a tent and the era of the
  workshop arrive when the builders finish.
- `SkillTree` keeps the jobs (oldest first). `tick(delta)` works on all of them side by side, divided by
  the `build` factor (Quick builders); a finished level emits `finished(id)` (and `Upgrades.changed`).
  `Main._process` ticks it; `Balance.play` ticks it too, and notes `finished_at`.
- **Era:** `SkillTree.era()` = 1 + the built `era` bonus. The workshop is the era-2 building; every
  era-2 node has `era = 2` and hangs on an era-1 node of its branch, so the tier opens everywhere at
  once when the workshop stands. Carts open with it (`ShopRules.cart_era`).
- **Saving:** `Upgrades.to_save()` has `"building"`: `[id, seconds of work left]` per job
  (`SkillTree.jobs_to_save` / `load_jobs`, loaded after the levels). A save without it stands complete.
- **Drawing:** `BuildSite` (src/home) is one building: a list of flat pieces per kind (tent, hut,
  workshop, table), drawn bottom up; while being built it shows `share` of its pieces in scaffolding.
  `Camp.sync(tree)` makes one site per bought level at its spot (`Camp.SPOTS`: kind, x, apart, scale)
  and sets each share from `SkillTree.progress`. A new piece puffs; a finished one puffs and lights up.
  The main tent is a `BuildSite` too. Unknown ids in `SPOTS` (era 3 later) need a kind in `BuildSite`.
- **Base layout** (from the doorstep): workshop -840, sorting table -600, tent -420, fire -250, press
  -70, woodpile 190, extra tents from 340, bunk huts from 880, lanterns from 1500 along the road.
  `Camp.WEST_X` is the left end; `Main.world_rect` starts there.
- **Builders** (`Builder`, src/crew, pink): `ShopRules.builders` per era (3, 5, 7). Not hired, no
  room, not in `bonks.gremlins` (never bonked). `Main._send_builders` spreads them over the sites being
  built each frame (`site_x`); they run there with a plank and hammer (`hammered` makes sparks and a
  knock). With nothing to build (`site_x` NAN) each has a little life: stroll, sit by the fire, wave,
  carry a plank from the woodpile (`Builder.Life`). The building's progress does not wait for them.
- **Menus:** the Crew page says "The builders are making room for 8 more" while tents or huts go up
  (`Upgrades.room(true)` counts them). A node being built has a pink ring filling up on the tree map;
  era-2 silhouettes say "era 2", and hovering one says "opens in era 2: Workshop".
- Balance (#49): the workshop stands after ~18 min, era 2 is bought out ~12 min later (until #51 adds
  the big gremlin and the factory), longest wait still the first hire (86 s).
