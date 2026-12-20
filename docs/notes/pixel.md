# Pixel art (spec 05, since #70)

## How the art is made

- `tools/art/draw.js` (Node, run by hand: `node tools/art/draw.js [sheet]`) draws every sheet pixel by pixel
  and writes PNGs to `src/art/`. It refuses any colour outside Endesga 32. The PNGs and their `.import`
  files are committed; CI does not need Node. After drawing, run Godot once with `--import`.
- `pixels.js` holds the palette, its colour roles and ramps (`P`), the canvas, helpers and the PNG writer;
  `draw.js` runs them all; `crew.js` the raccoons; `big.js` the bear and the golem; `things.js` the mountain things, finds, heavy things, clock, sparkle, the pile and
  the shade table; `foreman.js` the Foreman (#122: the crew's `raccoon()` with a white hard hat, brown vest,
  moustache and clipboard; walk 8, talk 3, point 2, wave 2, a row each, `PixelArt.FOREMAN_*`; pointing and
  waving use the crew's `wave` pose, a paw out beside the cheek); `scenery.js` the sky, stars, ground and road (strips that repeat seamlessly); `base.js`
  the buildings of the base (see "The base").
- **Arms have a normal length** (#153, spec 08 §7 D5). `crew.js`'s `reach()` throws if a paw is further from its
  shoulder than `ARM` (8.5 art pixels, raccoons, the Foreman and climbers; a hanging arm is 5-6) or `BEAR_ARM` (15,
  `big.js`; hanging, the bear's paws reach its hips). Paws up go out beside the head, never over it: the head is
  wider than the shoulders, so a normal arm cannot reach over it. The golem's pipe arms are not checked.
- A sheet touched up by hand in Pixelorama goes into `tools/art/hand-edited.txt`; the tool then leaves it alone.
- Layouts (cell sizes, rows, columns, frame counts) live twice: in the tool and in `PixelArt`
  (`src/art/pixel_art.gd`). `test_pixel_art` checks they agree and that every pixel is a palette colour.
- Sheets so far: `raccoons.png` (56x32 cells, wide for the drill, 8 to a row; a row per `PixelArt.Anim`
  for each `PixelArt.Kind`, the smasher once per tool; the feet at `RACCOON_FOOT`; `crew.js` throws if a frame sticks
  out of its cell), `things.png` (one row of 16x16 cells, named in `PixelArt.THING_PICTURES`: 30
  junk pictures, then the 14 finds as `find_<id>`), `heavy.png` (24x24, standing on the cell bottom),
  `clock.png` (16x40), `sparkle.png` (four 11x11 stars), `shades.png`, `pile.png`, `sky.png`, `stars.png`,
  `ground.png`, `road.png`, `bear.png` (72x80), `golem.png` (80x100; a last row with the four smoke
  frames and the shut eyes). Bear and golem have 5 cells to a row and their own frame counts
  (`BIG_FRAMES`, `big.js`'s `ANIMS`): each `Sheet` knows its `frames` and `columns`. `big.js` throws unless a frame's lowest row is the foot row.
- `vehicles.js` draws the vehicles in parts (see "Vehicles" below): `cart`, `puff`, `truck`,
  `truck_bed`, `digger`, `digger_arm`, `bucket`, `catapult`, `catapult_arm`, and `bundle` (four bales, 26x18, #147). Parts that turn are drawn
  once and turned by `rotPaste` (`pixels.js`): RotSprite-like, the picture is blown up 8 times with
  Scale2x and sampled back, so outlines stay unbroken and no colour is new. The drivers are `crew.js`'s
  raccoon `head` at 0.7, the truck's heap the real junk pictures of `things.js`.
- **30 kinds of junk, 15 kinds of thing.** Each of the 15 `ThingBook.junk()` kinds looks like one of two
  pictures of the same stuff (`PixelArt.JUNK_PICTURES`, picked by `noise(origin, 11)`), so prices, sounds,
  the balance and saves did not change. A typed `const Dictionary[StringName, PackedStringArray]` crashed
  the engine when indexed: the pairs are plain `Array`s.

## How it is drawn

- **One art pixel is `PixelArt.ART` = 4 world units.** At zoom 1 on a 1920x1080 window that is 4x4 screen pixels.
- Every worker is a `Sprite2D` (nearest filter, scale `ART`, `Gremlin.picture_of`) in `Gremlin._rig`. A job
  says which sheet (`_sheet()`, a `PixelArt.Sheet`: raccoons, bear or golem; it knows its cell, foot, rows
  and far dot) and which kind on it (`_pixel_kind()`; a smasher adds its tool level).
  An animation the sheet has no row for shows it standing. `_show_frame` picks the picture each frame, first match wins: a bonk (flying, `LANDED_SECONDS`
  squashed after each touchdown, stars, `GETTING_UP_SECONDS`), a cheer, the job's `_job_frame()` (smasher:
  wind up / hit / rest by its state; hauler: drop at the press (`DROP_SECONDS`, it stands still), push with a
  cart; builder: hammer by its blow, sit, wave, bow, dance; daredevil: sit in the cup, fly, tumble, stars),
  then walking (walk, or carry when `_carrying()`), else idle with a blink. Pictures that just take turns
  run at `ANIM_FPS` (`_beat`).
- **A raccoon stays square:** never scaled (its squash and stretch are in the frames), tumbles only by
  quarter turns, never hops while walking (the bob is in the pictures; see "The walk"). `flip_h` mirrors inside the cell, so `offset.x` moves to
  keep the feet in place. A hauler holds its load in front (`LOAD_AHEAD`), up one pixel on the walk's
  bobbing frames. Bought helmets do not show on raccoons (the smasher always wears its own).
- **The walk** (#96, spec 06 §10): 8 pictures a stride (`crew.js` `foot()`): a foot on the ground
  moves back 2 art pixels a picture, so a stride is `Gremlin.STRIDE` = 64 world units and the pictures
  follow the way walked (`_stride_on`, `walk_step`), not the time: no sliding at any speed. Up to
  `MAX_STRIDES` (3.5) a second it walks; faster (walk upgrades) the stride grows and it **bounds**:
  each step's four pictures play over the same 32 units on the ground, then the last one stays while
  it leaps (`hop`, `LEAP_RISE`, at most `LEAP`). Bear and golem never leap (`_can_leap`) and have
  their own `_stride`. A foot comes down (`_footfall`) each half stride.
  Body bob (`BOB`), tail swing (`TAIL`) and arm swing are in the pictures; carry and push use the
  same feet. The load bobs on pictures 1, 2, 5, 6; the cart's wheels turn every 2 pictures.
- **Start, stop, turn** (raccoons with free paws; a hauler without a cart, its pictures have the paws in
  front, `_eases`): START shows for the first `START_WAY` walked, STOP for `STOP_SECONDS` after it
  stops, TURN when `_step_towards` changes its facing: it stands `TURN_SECONDS` looking at the
  player (a tool rests beside it), then walks. A hauler's load sits before its belly meanwhile.
- **New moves:** CLIMB (from behind, paws above beside the head, by `_climb_way` / `CLIMB_CYCLE`:
  once per two rungs; a load rides on its back), SET (a hauler leaving its load at a belt or a lift
  stop, `_setting`; DROP stays for the press), RIDE (the bear holding the lift's rail, a bump every
  `RIDE_BUMP`; raccoons have the row too, for the base's lift in #97). `_show_frame` order:
  bonk, cheer, job, ride, climb, turn, start, walk/carry, stop, idle.
- **Far away** a raccoon is a square dot (`PixelArt.KIND_COLOURS`) of `DOT_PIXELS` screen pixels;
  `Main` sets `Gremlin.dot_size` from the zoom. The bear and golem dots are `BIG_DOT` times as big.
- **Bear** (`BigGremlin`): front view; WORK is the two-handed smash (fists raised beside the ears, slammed
  down in a V in front of the belly with sparks and dust, rest), on the smasher's states. No walking hop: the heavy bob is in the
  frames. `Gremlin.size` (= `big_scale`) keeps its head (bonks) and tumbling middle where the scaled
  blob had them; the node itself is no longer scaled.
- **Golem**: never mirrored (`Sheet.flips`). WORK is the stomp, timed in `_job_frame`: slam and ring by
  seconds since the slam (`SLAM_SECONDS`, `RING_SECONDS`, even if it steps meanwhile), then standing, then
  the leg up while `hop` lifts it; packing a pile looks the same. In the shaft it shows its cheer picture, on a long
  way it bounds (`_stride_on`: each leap half a stride). Its head never moves inside the frames, so the smoke (`_beat` at
  `SMOKE_FPS`) and the shut eyes (while `_blink`) are sprites laid over it (`_dress_picture`).
- **Heavy steps:** `Gremlin._footfall` (each time a walking foot comes down); bears and golems emit
  `stepped` and `Main` shakes the screen by `ScreenShake.STEP` (less in a crowd).
- **Lanes** (`Lanes`, spec 05 §3): three empty nodes in the world end the back, middle and front lanes;
  bears and golems go before the first (and stand `BACK_RISE` higher), raccoons before the second,
  vehicles before the third (`Fleet` gets `lanes.front_spot`). The hands, sparks and effects come after.
- Things are still `ThingBatch` meshes: `PixelArt.mesh_of` turns a sheet cell into one rectangle per run of
  same-coloured pixels (vertex colours, no texture). They lie upright and are nudged by whole art pixels.
  A heavy thing or the clock stands on the bottom of its cell (`ThingLook.Pixels.lift`).
- **Darker deeper, the lit edge** (`src/mountain/shade.gdshader` on the mountain's layers). Each mesh corner
  carries its palette index (UV.x) and whether it is a top or left edge pixel (UV.y, every other one, like
  a dither). Each thing in a batch carries its look as custom data (`ThingLook.look`): r = steps darker / 4
  by `MountainGrid.depth` (things between it and the air; `DEPTH_STEPS` 0, 1, 1, 2, and one in four inside
  a step darker), g/b = its top/left sees the sky (then those pixels turn sunset yellow/orange). The shader
  reads the darker colour from `shades.png`, so every pixel stays a palette colour. Loose copies (flyers,
  carried) have no shader and show their own colours. More than 2 steps darker read as noise.
- `Mountain._relook` works the looks out again around changed columns (marked in `_sync`, the depth reach
  to both sides), only from where a height in reach was or is. It costs about 1 ms at the 1-pixel stop with
  the end-of-spec crew. `look_of(id)` for tests.
- `ShadowWall` fills behind buried things with `pile.png` (dim junk, repeating) instead of a flat colour,
  so the inside looks packed.
- **Moving things:** `Mountain.jolt(centre, radius)` (every hit, stomp and mega hit, from `Main`): junk jumps
  1-2 pixels, a heavy thing shakes sideways (`JUMP`, `SHAKE`, 0.05 s a step). Falling things and flying debris
  are drawn at whole quarter turns and whole pixels (`Mountain._on_pixels`), landed debris lies at a quarter
  turn. `shown_pose(id)` is where a thing really shows. A find twinkles in pixels (`Sparkle.draw_frame`).
- The far picture's colour of a thing is its main colour, darkened by its patch (`FAR_STEPS`) and the pit, over
  `ShadowWall.BEHIND` by how much of its cell the picture covers.

## Vehicles (#74, spec 05 §5, §7)

- **Parts, not whole frames.** Each vehicle (`Vehicle`, src/vehicles) puts sprites (`PixelArt.part`) on
  its `_rig`: one sheet per part, a grid of equal cells, the same anchor in every cell (the feet, a
  hinge, a pivot). The sizes and anchors live in `vehicles.js` and `PixelArt`; the offsets between
  parts (`Truck.BED_FRONT`, `CHASSIS_TOP`, `PIPE_AT`, `Digger.PIVOT`, `BOOM`, `Catapult.PIVOT`) in the
  vehicle's script and in `vehicles.js`. Keep both in step.
- **Never turned or stretched:** a vehicle faces left with `scale.x = -1` only. Parts that turn have a
  picture per angle: `PixelArt.angle_picture` picks the closest, `picture_angle` says which angle it
  shows. The game keeps the real angle for its rules (`bucket_at`), but puts what hangs on an arm (the
  bucket, the raccoon in the cup) at the end of the *shown* picture, rounded to whole art pixels.
- **Truck:** body rows by bed (`bed_picture()`: how many of the shop's beds are smaller) and engine
  (turbo), columns wheels (a new picture every `WHEEL_STEP` art pixels driven) and honk
  (`HONK_SECONDS` after it sets off: the driver shouts, sound rings). The bed is its own sprite at its
  hinge: heap step by how full, or one of `TIP_PICTURES` tipped pictures (loaded until the load goes
  into the press at the top, then empty). Driving, the body and the bed bounce a pixel each, out of
  step. Exhaust puffs at `PIPE_AT` (row 1, with flames, for the turbo).
- **Digger:** arm (32 angles from -3.05 to 0.3) behind the body, the bucket in front, hanging level
  (`Scoop`: empty, full, tipping out for `TIPPING_SECONDS` after the dump). Tracks by distance
  driven, the beacon blinks.
- **Catapult:** 16 arm angles from 2.85 to 5.35, a row per arm length (`arm_picture()`). Winding up
  the rig shakes a pixel each way; after the fling the arm springs past the top (`OVERSHOOT`) and the
  whole catapult wobbles for `WOBBLE_SECONDS`.
- **Cart:** `cart.png` has a row each for the wheelbarrow, the handcart and the wagon (#145). `Hauler._cart` is a sprite anchored at the hauler's feet, mirrored with it (like
  `_show_frame`), wheels by walk step. What lies in the cart is in `_load`, which has `scale.x =
  _facing` so it stays in front. On a ladder the cart is hidden and the load is on its back.
- **Far away** a vehicle is a block of `DOT_BLOCK` raccoon dots in its main colour (`Gremlin.square_texture`).
- No glow lights on vehicles any more: the headlight is a dithered cone in the truck's picture.

## The base (#75, spec 05 §6, §7)

- `base.js`: a building's sheet (`PixelArt.BUILDINGS`: sheet, cell, frames, fps) has row 0 its animation
  standing and row 1 the four build steps; the anchor is the middle of the cell's bottom row.
  `buildingSheet` makes both rows from one `draw(cv, ax, ay, frame, still)`: the steps are the still
  picture (no smoke, sparks or Zs) cut to its bottom 0, 1/4, 1/2, 3/4, with scaffolding in front.
- Loops are drawn to wrap: smoke (three puffs at k = i * 4 + frame), "Z z", the Ferris wheel (8 frames
  turn it by one gondola), the cog (8 teeth).
- `BuildSite` shows `time * fps % frames` standing; its phase comes from its x. Calling `randf` there
  shifted the random numbers of every seeded test (`test_20`'s hauler failed), so don't. For the same
  reason `Camp._process` draws its press shake number every frame, as before.
- `Camp`: the press (`press.png`: a row per press level, the small press then car crushers; four frames
  of pressing, idle on frame 0; diamonds leave at `PixelArt.press_chute`), the drum fire (`FIRE_ORDER`),
  the woodpile, string lights (a sprite per pole, a row per distance; `LANTERNS_APART` 704 makes the
  spans whole pixels; the last pole stands alone), puffs (`puff.png`) and diamonds (`diamond.png`) on
  whole art pixels. No glow lights at the base: the light is in the pictures.
- `Shrine`: `museum.png`, `pedestal.png` (single, pair, flowers, the stone wall of the back row), the finds
  from `things.png`.

## The base grows upward (#97, spec 06 §10)

- `Camp.STACKS`: dens 3 to a stack, bunks 3 (so 3 + 2), the fridge tower 5 (its levels above the
  first are `fridge_floor`, one green fridge each). A new level stands on the one below at
  `below.position.y + below.box().position.y` (the top row of the lower picture), in front of it.
- The lower one switches its `BuildSite.look` to `<kind>_low` (`BuildSite.low_of`): a plank deck
  instead of its roof (no stovepipe, "Z z" or flag), one picture. `kind` stays what it is (tests and
  counts go by kind, pictures and boxes by look).
- `Camp.TALL`: the water tower (with the garage), the crane (factory, its hook holds the next
  fridge) and the chimney stack (boiler furnace). Built with the same share as their building, so
  the builders share out over both; `Camp.sites()` lists them first, so the newest building is still
  `sites_being_built().back()`.
- `BaseClimbs` (a child of the camp): a ladder beside each stack of dens (the bunks and fridges have
  theirs drawn in), and the small lift left of the fridge tower (`baselift.png` pallet,
  `baselift_top.png` beam, `POST` rails). The lift goes level by level and stops `LIFT_WAIT` at each.
- `Builder` stands `height` over the ground; `_go(x, at)` walks, climbs (CLIMB picture) or waits for
  the lift to stop at its level and rides it (RIDE), going down first when it is on another stack.
  Build spans are `Vector3(x, width, height)`. Life `UPSTAIRS`: it sits on a standing upper level.
- Nothing new is saved: the stacks come back from the tree's levels.

## The dusk junkyard (`Backdrop`)

- Four sprites on a canvas layer behind the world, back to front (#141, spec 08 §7: one sun, nothing shows
  twice): the bands (`sky.png`, 16 wide, dithered every 4 pixels, bottom row the horizon), the stars
  (`stars.png`, 960x540, see-through, `STARS_ABOVE` the horizon), the sun (`sun.png`, drawn once at
  `SUN_ACROSS` of the screen) and the heaps with cranes and wires (`heaps.png`, 3840 wide: a 4K screen
  shows no part of it twice). Only the heaps slide, with 0.2 of the world (`PARALLAX`).
- The sun's halo lightens the dithered bands behind it, so it must lie on a multiple of `SKY_DITHER` sky pixels.
- The horizon is put on the world's ground line every frame, on whole screen pixels. The sky's art pixels are
  as big as the world's at the pixel stops and 1 screen pixel further out.
- `road.png` has a strip of `ROAD_TALL` rows per road level (dirt, gravel, paved);
  `Backdrop.show_road(level)` picks it, called by `Main._show_base` with the built level of `paved_road`.
- **The earth (#182, PO picked "A"):** `ground.png` is `GROUND_STRIPS` strips of `GROUND_TALL` rows, darker the
  deeper; `Backdrop.earth_strip` picks one (`EARTH_FROM`). Only strips in view are drawn, shifted sideways per strip
  (`EARTH_SHIFT`) so no pattern stacks up. Where the mountain was dug away a darker back wall of the same earth shows
  (`pit_span`). From far away (an art pixel under one screen pixel) it is one flat colour, or it would flicker.
- **The road follows the digging (#182):** `road_to()` is the mountain's face, or the shaft's edge once it is dug.
  `road` is its own sprite, which `Main` puts in front of the mountain's shadow.
- Three surfaces that must never look alike: the road (dirt, gravel, paved), the walkway (thin metal grid,
  `grate.png`) and the belt (black rubber on visible rollers, small yellow cleats, staggered per lane).

## Zoom stops (`PixelZoom`)

- The view rests only on stops: n screen pixels per art pixel for n = the closest down to 1, then far stops
  (each 0.6 of the one before) down to the whole world. On 1920x1080: 1, 0.75, 0.5, 0.25, then the far view.
- The closest n is the biggest whole number that shows at least as much as 4 on 1080 lines:
  `floor(4 * screen_scale)`, `screen_scale = min(window / 1920x1080)`. The 1600x900 default window: 3 (zoom 0.9).
  The camera zoom is `n / (ART * screen_scale)`, which makes art pixels whole even though the view is
  stretched (`canvas_items`) to the window.
- Headless (tests) counts as a 1920x1080 screen: its window size is meaningless.
- The wheel calls `Main.step_zoom`: a slide of `PixelZoom.SLIDE_SECONDS` around the pointer, even in ratio.
  A notch during a slide goes on from where the slide was going. `zoom_to` still sets any zoom at once
  (tests, saves); a loaded save rests on the nearest stop. A window resize picks new stops.
- Pixel art is drawn down to the last pixel stop (`PixelZoom.is_near`); further out the far view.
- Not done: a window that is not 16:9 still gets black bars (`aspect = keep`), not background.
- Nothing glows any more (#77, `test_27`): chips, dust rings, confetti and the fist's ring are square
  palette pixels on the art grid (`PixelDots`; a ring thins out by leaving pixels away, never fades).
  A held thing shakes sideways by whole art pixels (`Hands._shake`); a flying find turns by quarter turns.
- `ThingKind.parts` (the old polygons of `ThingBook` and `FindBook`) are no longer drawn: they are only the
  outline `Mountain.pick` uses to tell which thing the mouse points at.

## The screen and the menus (#76, spec 05 §9)

- `tools/art/ui.js` draws `font.png`, `frames.png`, `icons.png` and `nodes.png`. Frames, icons and nodes
  are blown up `UI_SCALE` (3) times in the sheet itself: a nine-patch and a button icon are drawn at the
  size of their picture, and Godot cannot scale either.
- **Font** (`PixelFont`): a `FontFile` built at run time from `font.png` (`FONT_CHARS`, one cell each,
  ASCII plus "·"). Each letter is white with a dark outline baked in, so a font colour tints the white
  and the outline stays dark (a bitmap font cannot have Godot's outline). Widths come from the pixels;
  letters overlap by their outline, one pixel apart. `fixed_size` + `FIXED_SIZE_SCALE_INTEGER_ONLY`:
  sizes are `PixelFont.size(n)` (11 n), `MenuStyle.TEXT_SIZE` / `BIG_SIZE` / `HUGE_SIZE` = 2, 3, 4.
  `allow_system_fallback` is off: a letter the font lacks shows nothing (`PixelFont.can_write`, and
  `test_26` checks every text of the game).
- **Theme** (`MenuStyle.theme()`, `dress()`): the font, white text, buttons in `frames.png`. Main puts
  everything of the screen under `Main.hud`, dressed once with nearest filtering; the menus and the
  settings inherit it. Button looks (`MenuStyle.LOOKS`): `button`, `go` (green: can be paid now), `on`
  (yellow: the open menu), `danger` (red: start over); `look_of` tells which.
- The screen: title, money (+ `Income.rate_words`) and statues top left, "Mountain removed" top middle,
  the three menu buttons with icons and red badges (`Menus.bar_badges`) top right, keys bottom left.
- **Cards** (`Picture`): the real sprites (raccoon idle frame, bear, golem; vehicles put together from
  their parts at rest, with the offsets of their scripts), at the biggest whole scale that fits
  (`drawn_box` from the used pixels, at most 5). Locked: a flat dark silhouette by a small shader.
- **Tree map**: nodes from `nodes.png` tinted with the branch colour (white takes the colour), lines of
  square pixels on the 3-pixel grid, a pink bar inside a node while it is built.
- **"+120"** (`Camp.gains`): loads pressed within `GAIN_MERGE` add to the newest number; drawn on
  `Camp._bits` in the pixel font at one font pixel per art pixel, with the press diamond.

## The tree's icons and milestone nodes (#94, spec 06 §8)

- `tools/art/tree.js` draws `tree_icons.png` (16 px, one per `TREE_ICON_NAMES`), `milestones.png` (50 px,
  cut round, one per `MILESTONE_NAMES`) and `big_nodes.png` (72 px: the six node pictures of `nodes.png` at
  radius 26, then the gold frame, which is drawn untinted). Icons and pictures have a second row: the same
  as one flat dark colour, the silhouette of a far node. All three are blown up `UI_SCALE` times.
- Icons are 14 x 14 strings of palette codes (ragged rows are padded, then centred and outlined); the ring,
  rings and Ferris wheel are drawn in code. Milestone pictures reuse the game's sprites (the bear's and
  golem's idle frames, the drill smasher, ladder, planks, posts, lift, belt and drum tiles).
- A node names its picture in the data (`SkillNode.icon`). A node with `opens` is a milestone
  (`is_milestone`): it is also a big step for the "Next" line. `test_skill_tree` checks every icon exists.
- `TreeMap.look_of(id)` says how a node looks (big, icon, silhouette, pulsing, the "era N" or wait line);
  `_draw_node` draws exactly that and `test_33` reads it. A milestone's picture is dimmed until bought.
  The level is a badge on the bottom right; the hover list (`opens_list`: the `opens` words, then
  `SkillTree.opened_by`) is drawn on the map beside the node, so the map never changes size.
- The spots in `skill_tree.tres` were spread 1.6 times for the bigger nodes (same shape). A throwaway
  overlap check (circles plus name and price boxes) found 0 overlaps after that.

## Clips for pull requests (spec 05 §7)

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools/hidden.ps1 --path . --resolution 1920x1080 --fixed-fps 20 -s tools/clip.gd -- mode=crew out=<dir>
node tools/art/gif.js <dir> crew.gif 1 5        # mode=zoom: shrink 3
```

Options: `tool=0..3` (the smashers' tool), `events=1` (a hauler is bonked, then everyone cheers),
`trucks`, `diggers`, `catapults`, `cart=1|2`, `pile=N` (things knocked loose first), `home=<x>` (a short
road keeps a truck's trip in view), `follow=truck|digger|catapult|hauler` with `look=x,y` (the camera
follows it), `smashers=0` / `haulers=0` (the first one stands still too). The #74 clips:
`trucks=1 pile=6 home=-700 follow=truck look=-40,-110 crop=1280x720 seconds=12 smashers=0 haulers=0`,
`trucks=1 diggers=1 pile=60 follow=digger look=-260,-130 crop=1280x720 seconds=9`.
The base: `follow=home`, `base=1` (every building, the crusher pressing, lights, three finds),
`build=<node> buildspeed=<x> with=<node,...>` (one building goes up), `zoom=<1-4>`, `pan=<units/s>`.
The #75 clips: `base=1 follow=home zoom=2 look=-1420,-160 pan=250 seconds=10 crop=1280x720`,
`build=factory with=workshop buildspeed=6 follow=home look=-1440,-180 seconds=10 crop=960x540`,
`base=1 follow=home look=-200,-100 seconds=4 crop=960x540` (and `look=2280,-110` for the museum;
`statues=N` puts the first N finds home, e.g. `base=1 statues=20 follow=home look=2600,-150`, #121).
The screen and menus: `mode=screen follow=home look=-200,-150 money=600 seconds=10` (loads arrive, then
Crew, Tree and Vehicles open in turn), `gif.js ... 2 5`. The tree: `mode=tree node=press hover=workshop
money=650 with=tents,press,big_mallet,level_1,level_2,quick_feet,ladders seconds=5` (#94).
To look at a sheet without the game, write a throwaway node script that scales it up 4x with `png()`.

GIFs go on the orphan branch `clips` (`clips/<issue>/…`), not on `main`; the PR links them with
`https://github.com/<owner>/<repo>/blob/clips/<issue>/<name>.gif?raw=true`.
