# The mountain

- `MountainGrid` is the truth: **every column is a stack of thing ids**, so nothing can float and there are no
  holes. An id is the thing's first cell; its sort, tint, tilt and nudge follow from it (`ThingLook`).
  Saved by `to_save` / `load_save` ([saving.md](saving.md)). Columns below 0 are the empty ground in front (`apron`).
- Removing drops what lay above. A column more than `max_step` above a neighbour slides, in waves
  (`slide_seconds`); the steeper, the more things per wave. With one thing per wave, fast digging outran the
  slides and left cliffs standing.
- **Walls crumble (#181, spec 08b §5):** a column more than `crumble_step` (7) above where it slides to goes again up to
  `crumble_waves` (3) times in the same wave (`MountainGrid.settle_step`), so a wall becomes a slope in a moment.
  `Balance._slope` knows it: the steps at the face stay near `crumble_step` until the digging outruns that too.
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
  below 0.3, `FarMountain` draws the whole mountain and pit as one picture instead (see below).
- **Measured** on the product owner's PC (RTX 4080 SUPER, 1920x1080, vsync off): 360-410 fps average with
  slides running, worst frame 11 ms. Synthetic: 1500 things all moving, 217 fps. A weaker PC was not measured.
- Pull time, slide limits, gravity and sizes are in `data/mountain_rules.tres`.

## The pit and the big world (#88, spec 06 step 1)

- Sizes in `mountain_rules.tres`: 1800 columns, 600 rows, `pit_rows` 600: **2,023,170 things**, all real.
  The counter is `stock.arrived / grid.total` (the untouched count); `total_things` is gone.
- Rows below 0 are the pit, under every mountain column (not under the apron). A column's stack starts at
  `floor_row(column)` (-pit_rows, or 0 in front); `height(column)` is the first row above its top, so it
  can be negative. Ids: `(row + pit_rows) * columns + column`; `cells()` is how many there can be.
- The mountain rises from the foot and falls away at the back (`_profile`, two noise ramps).
- Heavy things: `heavy_per_mille(row)` adds `pit_heavy_per_mille` x depth / pit_rows in the pit.
  `ThingLook.pit_steps`: one step darker under the ground, `PIT_STEPS` (2) from halfway down.
- `noise` is `MountainGrid.noise_of`: plain 32-bit products and shifts, so `far.gdshader` gets the very same
  numbers. **Change both together.** This changed every thing's look and where the heavy things are.
- Saving: `_kept` counts per column how many bottom things were never disturbed (removing or sliding at
  index i lowers it to i); only the ids above are saved. Saves from before the pit are converted first
  (`OldSave`, [saving.md](saving.md) "Saves from before the pit"). The grid also saves its `clock` id and
  `extra` (things beyond its own shape, counted in `total`), both only ever set by a converted old save.
- Near view: drawings exist only in the view's columns **and rows** (`_bottom` to `_top`). `_sync` undraws
  what fell below the view: removals scan at most `_dropped` rows below, slides from `grid.slid_from`.
- Far view: `FarMountain` keeps the ids (one pixel row per column), `far.gdshader` works out kind, picture,
  patch and pit shade from the id like `ThingLook.far_slot` / `far_steps` with `far_table` (colours) and
  `patch_image`. Clock and finds are flagged in the last byte. Unit tests keep `far_slot` equal to the real
  look; **`tools/far_check.gd` (run with a window) checks the real GPU** against `ThingLook.far_colour`:
  0 wrong of ~37,000 (a wrong salt gives ~13,000).

## A clear edge (#182, spec 08b §6)

- `ShadowWall.outline(grid, first, last, bottom)` gives the rim as world rects one art pixel thick: light on tops,
  darker on sides. The dark fill reaches all the way to it, so the mountain ends in a line and not in loose things.
- **Nothing loose lies over the mountain:** `Debris` clamps what comes to rest to `_right_of(level)`, just in front of
  the face. When a slide moves the face left, `_push_along` shifts the whole heap and the bundles with it.

## Heavy things (#30) and cracks (#117, spec 07 §6)

- Suitcases and armchairs (`ThingBook.heavy()`, `ThingKind.heavy`). Like a thing's look, being heavy follows
  from where it first lay (`heavy_per_mille` of the cells from `heavy_first_column` on, in
  `mountain_rules.tres`). A find is never heavy. Drawn `heavy_growth` bigger, a little brighter, in the
  top layer.
- **Cracks:** every hit cracks a heavy thing instead of taking it. `MountainGrid.crack(id, hits)` adds to
  `cracks[id]`; at `heavy_hits` (24; the clock `clock_hits`, 48) it moves to `broken` and is normal junk
  from then on: `is_heavy` is false, `ThingLook.kind_of` gives a junk kind (so it is drawn, taken and
  pressed as junk) and `big_kind_of` still says what it was. Its cached picture key is reset.
  `cracks` and `broken` are saved with the grid (`crack_ids`, `crack_hits`, `broken`); older saves have none.
  The numbers were doubled in #181, so that one fist level can be one crack. The save says how many hits a big thing
  took (`heavy_hits`); without it, it was 12 and the cracks are converted (`MountainGrid.load_save`).
- How hard each hitter cracks (data): `CrewRules.tool_cracks` by tool level (2, 4, 6, 8: the drill
  breaks one in 3 hits), `big_cracks` (a bear, 8), `stomp_cracks` (a golem, every heavy thing in its
  circle, 8), `MountainRules.hand_cracks` (a punch, 2, and 1 more per fist level). A heavy thing that slides down `fall_crack_rows`
  rows or more at once gets `fall_cracks` (`settle_step` fills `fell_cracked`: id -> landing column).
- `Mountain.crack(at, hits)`: cracks it, makes it jolt, redraws it as junk when it broke (`_redraw`, shared
  with `make_find`) and emits `cracked(at, kind, broke)`. `Main._on_cracked`: a small orange flash and
  a knock; a break is the big moment (`_on_heavy_broken`: flash, thud, shake and
  `Effects.burst`, big chips of its own colour; no words since #141). The clock's big moment stays when it comes down.
- **The cracks drawn:** `CrackMarks` (src/mountain/crack_marks.gd, over the thing layers) draws dark
  pixel lines from the middle of each cracked thing in view, one more line per quarter cracked
  through (`lines_for`, `pixels_of`: fixed by where it first lay). Redrawn every frame while any thing
  is cracked (there are few).
- A smasher's `cell_in_row` takes the first reachable thing of a row, heavy or not (no passing by any
  more); its strike cracks a heavy one once per hit and takes it only when that breaks it.
  `_find_target` prefers a cracked big thing in reach, so the crew finishes what it started.
  The fist cracks the thing shaking in it (`Hands._pop`); the punch that breaks it takes it.
  `MountainGrid.can_take(at, strong)` is only used by `loosen` now: the catapult's crater (`strong`)
  still takes heavy things whole; they are worth more at the press (`camp_rules.tres`).
- Far away the shader still shows a broken thing as the big thing it was (one pixel; not worth a flag).
- `test_cracks` (unit), `test_16_heavy` (hands, little mallet, drill, bear, a face of only big things,
  saving), `test_17_clock`.

## The grandfather clock (#31)

- `MountainGrid.clock_id`: the top thing of `clock_column` (6) in the untouched mountain, so it is in the
  first view and needs no saving. Always heavy, never a find (`Finds` skips heavy tops). Drawn as
  `ThingBook.grandfather_clock()`, `clock_growth` bigger, almost upright (`ThingLook.CLOCK_TILT`).
- Digging at the foot makes it slide down; there the crew cracks it (`clock_hits`), a bear fastest.
- When it comes loose, `Main._on_clock_down`: three bongs (`Sounds.CLOCK`) and the "done" chime, confetti,
  full shake, the note, and every gremlin and builder `cheer`s for `CLOCK_CHEER_SECONDS`
  (`Gremlin.cheer`: jumps, stops its job meanwhile). Then the game goes on; the clock is hauled like
  junk and is worth 200 diamonds.
