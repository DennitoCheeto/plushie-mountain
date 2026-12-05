# The mountain

- `MountainGrid` is the truth: **every column is a stack of thing ids**, so nothing can float and there are no
  holes. An id is the thing's first cell; its sort, tint, tilt and nudge follow from it (`ThingLook`).
  Saved by `to_save` / `load_save` ([saving.md](saving.md)). Columns below 0 are the empty ground in front (`apron`).
- Removing drops what lay above. A column more than `max_step` above a neighbour slides, in waves
  (`slide_seconds`); the steeper, the more things per wave. With one thing per wave, fast digging outran the
  slides and left cliffs standing.
- The untouched face is partly at the limit (`critical_percent`), so digging sets things sliding. One removal at
  the face: median 8 slides, 90th percentile 25, most 33.
- Reachable = touches open space on one of four sides. Only those can be removed, so **one hit drops only the
  few things above a surface cell**; about 40 things move at once at most. Big avalanches need something that
  takes a lot at once (the catapult, #29).
- Drawing: every thing in view has a pose (`Mountain.Drawn`) that simply moves when it falls; things of one
  shape are drawn in one `ThingBatch`, in four layers that hide the row order. `ShadowWall` draws the dark
  behind buried things. Nothing outside the view is drawn. Tests ask `is_drawn`, `is_shown`, `drawn_pose`,
  `shown_pose`, `look_of`. Pixel looks, darkening by depth, jumps and shakes: [pixel.md](pixel.md).
- The view moves: `Main.camera`, `Main.zoom_to` (around a screen point), `Main.look_at_point`, `Main.to_world`
  (clicks), `Main.to_screen` (labels). `ViewBounds` keeps it between zoom 1 and the whole world (`Main.world_rect`:
  base, road, mountain) and inside that world; a view taller than the world rests on the ground. Wheel zooms around
  the pointer, right drag and A/D or the arrow keys move it (#45). Zoomed out
  below 0.3, `FarMountain` draws the whole mountain as one picture instead ([speed.md](speed.md)).
- **Measured** on the product owner's PC (RTX 4080 SUPER, 1920x1080, vsync off): 360-410 fps average with
  slides running, worst frame 11 ms. Synthetic: 1500 things all moving, 217 fps. A weaker PC was not measured.
- Pull time, slide limits, gravity and sizes are in `data/mountain_rules.tres`.

## Heavy things (#30)

- Suitcases and armchairs (`ThingBook.heavy()`, `ThingKind.heavy`). Like a thing's look, being heavy follows
  from where it first lay (`MountainGrid.is_heavy`: `heavy_per_mille` of the cells from
  `heavy_first_column` on, in `mountain_rules.tres`), so nothing extra is saved. A find is never heavy.
  Drawn `heavy_growth` bigger, a little brighter, in the top layer.
- `MountainGrid.can_take(at, strong)`: reachable, and not heavy unless `strong`. Hands are never strong:
  the thing shakes in the hand (`Hands._stuck`) and `too_heavy` shows "Too heavy!". The fist skips them.
- `Smasher.is_strong()`: tool level >= `heavy_tool_level` (crew_rules, 3: the drill). Big gremlins are
  always strong, golems stomp them loose too. A weak smasher's `cell_in_row` passes heavy things by and
  takes the first thing behind them it can reach (at most `PAST_HEAVY` columns), and it stands at that
  thing, so heavy things gather at the foot until a big gremlin comes.
- When one comes loose, `Main._on_heavy_broken`: orange flash, thud, shake, "Crack! The suitcase broke loose."
  They are worth more at the press (`camp_rules.tres`).

## The grandfather clock (#31)

- `MountainGrid.clock_id`: the top thing of `clock_column` (6) in the untouched mountain, so it is in the
  first view and needs no saving. Always heavy, never a find (`Finds` skips heavy tops). Drawn as
  `ThingBook.grandfather_clock()`, `clock_growth` bigger, almost upright (`ThingLook.CLOCK_TILT`).
- Digging at the foot makes it slide down; it waits there for a big gremlin (or the drill, or a golem).
- When it comes loose, `Main._on_clock_down`: three bongs (`Sounds.CLOCK`) and the "done" chime, confetti,
  full shake, the note, and every gremlin and builder `cheer`s for `CLOCK_CHEER_SECONDS`
  (`Gremlin.cheer`: jumps, stops its job meanwhile). Then the game goes on; the clock is hauled like
  junk and is worth 200 diamonds.
