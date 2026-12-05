# Pixel art (spec 05, since #70)

## How the art is made

- `tools/art/draw.js` (Node, run by hand: `node tools/art/draw.js [sheet]`) draws every sheet pixel by pixel
  and writes PNGs to `src/art/`. It refuses any colour outside Endesga 32. The PNGs and their `.import`
  files are committed; CI does not need Node. After drawing, run Godot once with `--import`.
- `pixels.js` holds the palette, its colour roles and ramps (`P`), the canvas, helpers and the PNG writer;
  `draw.js` the raccoons; `things.js` the mountain things, finds, heavy things, clock, sparkle, the pile and
  the shade table; `scenery.js` the sky, stars, ground and road (strips that repeat seamlessly).
- A sheet touched up by hand in Pixelorama goes into `tools/art/hand-edited.txt`; the tool then leaves it alone.
- Layouts (cell sizes, rows, columns, frame counts) live twice: in the tool and in `PixelArt`
  (`src/art/pixel_art.gd`). `test_pixel_art` checks they agree and that every pixel is a palette colour.
- Sheets so far: `raccoons.png` (32x32 cells; per kind four rows: walk 4, work 3, idle 2, carry 4 frames; the
  feet at `RACCOON_FOOT`), `things.png` (one row of 16x16 cells, named in `PixelArt.THING_PICTURES`: 30
  junk pictures, then the 14 finds as `find_<id>`), `heavy.png` (24x24, standing on the cell bottom),
  `clock.png` (16x40), `sparkle.png` (four 7x7 frames), `shades.png`, `pile.png`, `sky.png`, `stars.png`,
  `ground.png`, `road.png`.
- **30 kinds of junk, 15 kinds of thing.** Each of the 15 `ThingBook.junk()` kinds looks like one of two
  pictures of the same stuff (`PixelArt.JUNK_PICTURES`, picked by `noise(origin, 11)`), so prices, sounds,
  the balance and saves did not change. A typed `const Dictionary[StringName, PackedStringArray]` crashed
  the engine when indexed: the pairs are plain `Array`s.

## How it is drawn

- **One art pixel is `PixelArt.ART` = 4 world units.** At zoom 1 on a 1920x1080 window that is 4x4 screen pixels.
- Raccoons are a `Sprite2D` (nearest filter, scale `ART`) in `Gremlin._rig`. A job says which raccoon it is
  with `_pixel_kind()` (-1: still a glowing blob: big gremlins and golems until step 4). `_show_frame` picks
  the picture each frame: walking (`_step_towards` ran: walk, or carry when `_carrying()`), then the tool's
  angle (wound up / striking: work 0 / 1), else idle with a blink. Walking wins over the tool, so a raccoon
  that just got up does not walk in its "hit" picture. A raccoon does not breathe (no idle stretch), so its
  pixels stay square at rest. `flip_h` follows the way it last walked.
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
- The far picture's colour of a thing is its main colour, darkened by its patch (`FAR_STEPS`), over
  `ShadowWall.BEHIND` by how much of its cell the picture covers.

## The dusk junkyard (`Backdrop`)

- The sky strip (960 wide, its bottom row the horizon) and the star tile above it are sprites on a canvas
  layer behind the world; the horizon is put on the world's ground line every frame, on whole screen
  pixels. The sky's art pixels are as big as the world's at the pixel stops and 1 screen pixel further
  out (the crane and sun dwarfed the mountain otherwise). It slides with 0.2 of the world (`PARALLAX`).
- The ground (`ground.png`, 70 rows) and the road (home to the foot of the mountain) are repeating
  sprites in the world; below them the darkest colour.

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
- Still glowing (for #77): the find's soft light, the teal light at the face, hit flashes.

## Clips for pull requests (spec 05 §7)

```
Godot_..._console.exe --path . --resolution 1920x1080 --fixed-fps 20 -s tools/clip.gd -- mode=crew out=<dir>
node tools/art/gif.js <dir> crew.gif 1 5        # mode=zoom: shrink 3
```

GIFs go on the orphan branch `clips` (`clips/<issue>/…`), not on `main`; the PR links them with
`https://github.com/<owner>/<repo>/blob/clips/<issue>/<name>.gif?raw=true`.
