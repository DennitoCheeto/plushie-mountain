# Pixel art (spec 05, since #70)

## How the art is made

- `tools/art/draw.js` (Node, run by hand: `node tools/art/draw.js [sheet]`) draws every sheet pixel by pixel
  and writes PNGs to `src/art/`. It refuses any colour outside Endesga 32. The PNGs and their `.import`
  files are committed; CI does not need Node.
- A sheet touched up by hand in Pixelorama goes into `tools/art/hand-edited.txt`; the tool then leaves it alone.
- Layouts (cell sizes, rows, columns, frame counts) live twice: in the tool and in `PixelArt`
  (`src/art/pixel_art.gd`). `test_pixel_art` checks they agree and that every pixel is a palette colour.
- Sheets so far: `raccoons.png` (32x32 cells; per kind four rows: walk 4, work 3, idle 2, carry 4 frames; the
  feet at `RACCOON_FOOT`), `things.png` (16x16 cells; a column per thing, a row per shade, darkest first),
  `clock.png`. The things are placeholders from the samples until step 2 (#71).

## How it is drawn

- **One art pixel is `PixelArt.ART` = 4 world units.** At zoom 1 on a 1920x1080 window that is 4x4 screen pixels.
- Raccoons are a `Sprite2D` (nearest filter, scale `ART`) in `Gremlin._rig`. A job says which raccoon it is
  with `_pixel_kind()` (-1: still a glowing blob: big gremlins and golems until step 4). `_show_frame` picks
  the picture each frame: walking (`_step_towards` ran: walk, or carry when `_carrying()`), then the tool's
  angle (wound up / striking: work 0 / 1), else idle with a blink. Walking wins over the tool, so a raccoon
  that just got up does not walk in its "hit" picture. A raccoon does not breathe (no idle stretch), so its
  pixels stay square at rest. `flip_h` follows the way it last walked.
- Things are still `ThingBatch` meshes: `PixelArt.mesh_of` turns a sheet cell into one rectangle per run of
  same-coloured pixels (vertex colours, no texture), so nothing else had to change. They lie upright
  (no tilt) and are nudged by whole art pixels. The felt shader is no longer used by the mountain.
- The far picture's colour of a thing is its main colour over `ShadowWall.BEHIND`, by how much of its
  cell the picture covers, so far and near look alike.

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

## Clips for pull requests (spec 05 §7)

```
Godot_..._console.exe --path . --resolution 1920x1080 --fixed-fps 20 -s tools/clip.gd -- mode=crew out=<dir>
node tools/art/gif.js <dir> crew.gif 1 5        # mode=zoom: shrink 3
```

GIFs go on the orphan branch `clips` (`clips/<issue>/…`), not on `main`; the PR links them with
`https://github.com/<owner>/<repo>/blob/clips/<issue>/<name>.gif?raw=true`.
