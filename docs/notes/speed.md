# Speed (#44, spec 04 step 1; #70, spec 05 step 1)

## How to measure

`tools/bench.gd` plays the game with a big crew, every upgrade bought and a slide kept going, the view
following the face of the mountain. Run it with a hidden window (`tools/hidden.ps1`, [tooling.md](tooling.md)) and
vsync off (headless measures only the scripts). Hidden and visible runs were never compared: compare hidden runs
only with hidden ones, not with the older numbers below.

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools/hidden.ps1 --path . --disable-vsync --resolution 1920x1080 -s tools/bench.gd -- gremlins=200 zoom=0.25 seconds=15
```

Since #70 pass `--resolution 1920x1080`: the default window is 1600x900, where the zoom stops are 0.9, 0.6
and 0.3 instead of 1, 0.75, 0.5 and 0.25 ([pixel.md](pixel.md)).

Options: `gremlins`, `zoom`, `seconds`, `shot=<png path>`, `invisible=debris,effects,mountain` (hide a part to
see what it costs), `off=bonks,effects` (stop a part's scripts). The random numbers are seeded, so runs compare;
look at the slowest 1 % of frames, not only the average. Six smashers for every four haulers, all with drills,
is far harsher than real play.

Since #52 the bench buys every node of the tree (all eras) and takes `bigs`, `golems`, `trucks` and
`diggers`, since #65 also `catapults` (big kinds count in `gremlins`). The crew the balance check ends
spec 04 with: `gremlins=200 bigs=33 golems=21 trucks=8 diggers=4 catapults=3`.

It prints `update_ms` (all scripts of a frame), `render_cpu_ms` and `gpu_ms` (drawing) per frame. Runs of the
same setup vary by up to 15 fps (the simulation drifts with frame timing): run 20 seconds, twice. Keep the
window uncovered: a covered window is not drawn and shows far too many fps (and `update_ms=0.0`).

To find what costs, time each `_process` with `Time.get_ticks_usec()` into a static dictionary and print it
from the bench (done by hand in #65, then removed); `off=` and `invisible=` only give rough hints.

## Measured (product owner's PC, RTX 4080 SUPER, 1920x1080 window, 2026-11-30)

| Crew | Zoom 1 | Zoom 0.6 | Zoom 0.3 | Zoom 0.1 |
|------|--------|----------|----------|----------|
| 40 before #44 | 78 fps | | | |
| 200 before #44 | 15 fps | | | |
| 40 | 248 fps, slowest 1 %: 5 ms | 220 | 224 | 369 |
| 200 | 104 fps, slowest 1 %: 13 ms | 83, 18 ms | 71, 19 ms | 154, 12 ms |
| end of spec 04, every node (#52) | 46 fps, scripts 42 ms | 41 | 41 | 67 |
| same, with 3 catapults, after #65 (2026-12-04) | 79 fps, slowest 1 %: 22 ms | 81, 22 ms | 63, 31-35 ms | 107, 22 ms |

### Pixel art (#70, spec 05 step 1, 2026-12-04, 15 s each, 1920x1080)

Raccoon sprites for haulers and smashers, the mountain as pixel meshes (placeholder junk), big gremlins and
golems still blobs. Zoom 0.15 is the first far stop.

| Crew | 4 px (zoom 1) | 3 px (0.75) | 2 px (0.5) | 1 px (0.25) | far (0.15) |
|------|---------------|-------------|------------|-------------|------------|
| 200 raccoons | 135 fps, slowest 1 %: 16 ms | 130, 15 ms | 118, 17 ms | 106, 21 ms | 172, 14 ms |
| end of spec 04 (bigs, golems, vehicles) | 119, 16 ms | 117, 16 ms | 111, 16 ms | 96, 19 ms | 150, 15 ms |

The 1-pixel stop shows the most things one by one and is the tightest (scripts 6.6 ms, drawing 3.6 ms).
A raccoon is one sprite instead of a blob shader, face, helmet and tool: the old look gave 63-107 fps.

### The junk mountain and the dusk sky (#71, 2026-12-05, end-of-spec crew, 15-20 s each)

The same PC ran slower that day, so `main` was measured again next to the branch:

| | 4 px (zoom 1) | 2 px (0.5) | 1 px (0.25) | far (0.15) |
|---|---|---|---|---|
| `main` (after #70) | 95 fps, 820 draw calls | 82, 864 | 73, 1,100 | 117, 717 |
| #71 | 116 fps, 196 draw calls | 96, 211 | 75-76, 445 | 136, 263 |
| #74 (pixel vehicles) | 130 fps, 188 draw calls; slowest 1%: 15.6 ms | | 98, 278; slowest 1%: 28.2 ms | |

Shading in the shader instead of a mesh per shade cut the draw calls about four times. Working out the
looks after changes (`Mountain._relook`) costs about 1 ms of scripts at the 1-pixel stop.

### End of spec 05 (#77, 2026-12-06, end-of-spec crew, 20 s each, 1920x1080)

Everything in pixel art, no glow left. Average fps, slowest 1 % of frames, scripts per frame:

| 4 px (zoom 1) | 3 px (0.75) | 2 px (0.5) | 1 px (0.25) | far (0.15) |
|---|---|---|---|---|
| 114, 19 ms, 7.2 ms | 102, 25 ms, 8.1 ms | 98, 28 ms, 8.4 ms | 74-76, 35-41 ms, 10.8 ms | 129, 28 ms, 6.7 ms |

At the 1-pixel stop `main` (#76) measured the same that day (72-75 fps, slowest 1 %: 39-44 ms): the
clean-up costs nothing. The average stays above 60 everywhere; the slowest frames (scripts, in big
avalanches with ~1,400 things in the air and ~14,000 mountain sprites in view) dip below it.

### The big world (#88, spec 06 step 1, 2026-12-06, end-of-spec crew, 20 s each, 1920x1080)

About 2 million things (1800 columns, 600 rows, a pit 600 deep). Average fps, slowest 1 % of frames,
scripts per frame:

| 4 px (1) | 3 px (0.75) | 2 px (0.5) | 1 px (0.25) | far 0.15 | far 0.054 | whole world (0.02) |
|---|---|---|---|---|---|---|
| 136, 18 ms, 6.2 ms | 128, 21 ms, 6.6 ms | 122, 33 ms, 6.7 ms | 92, 34 ms, 9.0 ms | 202, 11 ms | 157-165, 16-33 ms | 175, 17 ms |

Faster than the end of spec 05 at every stop: only what is in view is drawn, also below it (`Mountain._bottom`).
One run each at 0.5 and 0.054 had a single frame of 0.2-0.5 s that did not come back on a second run.
Building the world takes ~25 ms, the far picture ~0.3 s once at start (mostly `ThingLook.patch_image`).

### Notes on the spec 04 numbers above

Before #65 the end-of-spec crew was under 60: the cost grew with what era-3 smashers knock loose (about
1,300 things in the air, 2,000 lying). After #65, zoom 0.3 is the tightest (scripts ~10 ms, drawing ~5 ms);
the slowest frames come in big avalanches (3,000 things in the air at once).

## What made it slow, and the fix

- **Draw calls.** Every shape drawn on its own is a draw call. A gremlin's face, tool and helmet were drawn
  shape by shape (about 40 calls a gremlin): 16,000 calls a frame with 200. They were then drawn into one
  shared mesh each; since spec 05 a worker is one sprite (the blob and `Pen` were removed in #77).
- **Things.** Every thing in the mountain, and every loose thing, was a `MeshInstance2D` (one call each).
  `ThingBatch` (a `MultiMeshInstance2D`) now draws all things of one shape at once; the mountain has one per
  shape and layer, `Debris` one per shape for flying and lying things. Carried things are still single nodes.
- **Sparks.** Lines and arcs are not batched; since #77 chips and dust rings are plain square rectangles
  (`PixelDots`), all in one batch. A big crew makes fewer chips per hit and thinner rings.
- **Dots.** Far away all workers' dots are drawn on `Gremlin.DOT_Z`, so they come one after another and
  batch. What is behind them (sky, ground, mountain, home) is on `Main.BEHIND_DOTS_Z`.
- **Bonks** checked every head against every falling thing (~10 ms with 200). Heads are now sorted into
  strips of the ground first.
- **The skill tree (#65)** was asked every frame by every gremlin (helmet, tool, walk and swing speed),
  and each answer walked the whole tree. `SkillTree` now keeps the answers until a level is bought, a
  building stands or levels are loaded (`_forget`). This alone took the end-of-spec crew from 35 to 47 fps.
- **A strike (#65)** lined up its column's drawings for every thing it took (a mega hit takes dozens):
  `Mountain.remove` now marks the column and `_flush` lines it up once, at the end of the frame or as soon
  as anyone asks the mountain about its drawings. `MountainGrid.face` remembers where each row's front
  was (taking things only moves it in; a slide clears it); smashers share where the foot is
  (`Smasher._feet`, kept until `MountainGrid.changes` moves).
- **Fist, stomp and crater (#65)** looked through the whole circle again for every thing taken: the quake
  fist froze the game for ~200 ms. `Mountain.loosen` now sorts the circle once and takes the same things.
- **Flying things (#65)** keep their pose in `Debris.Bit`; only the position is copied to the node each
  frame, turn and size when they come to rest. Setting a flying thing.s node
  position has no effect (tests keep the gremlin under the thing instead). Bonks only look at things
  between the highest and the lowest head.
- **Moving the view** only touches the columns and rows at the edges that moved; a column change only
  recomputes things that changed cell (`Mountain.Drawn.cell`).

## Zoom levels (`Main`, stops since #70: [pixel.md](pixel.md))

| Zoom | Mountain | Workers and vehicles |
|------|----------|----------------------|
| down to the 1-pixel stop (0.25 on 1080) | thing by thing | in full |
| further out | `FarMountain`: a shader draws each cell as a lump from its id | square dots, blocks |

- `FarMountain` is built at start and keeps one row of pixels per column (its ids, bottom up); a changed
  column is copied over while shown, sent to the graphics card at most every 0.1 s. `far.gdshader` colours
  each cell from its id ([mountain.md](mountain.md) "The pit and the big world").
- Zoomed out, the mountain has no single things, so things falling inside it cannot bonk anyone.

## Left for later

- Carried things are one draw call each (~300 with 80 haulers); hiding them did not change the speed in #65.
- Flying things are still a node each (haulers, finds and saving need one); a strike makes one per thing
  it takes (~50 µs each). Next step if needed: keep loose things as data only.
- A gremlin's body has its own shader material (tint, wobble), so 200 bodies are 200 calls.
- The far picture's lumps look like dots at 0.3; the switch is visible. Not changed in #45: ask the PO first.

### Conveyor belts (#91, 2026-12-06, end-of-spec crew, every node bought, 20 s, 1920x1080)

| | 1 px (zoom 0.25) | 4 px (zoom 1) |
|---|---|---|
| `main` before #91 | 54 fps, slowest 1 % 61 ms | 77 fps, 36 ms |
| #91, a node per thing on a belt | 48 fps, 68 ms, 892 draw calls | 71 fps, 51 ms |
| #91, belt things in `ThingBatch`es (`Conveyors._show`) | 57 fps, 69 ms | 84 fps, 39 ms |

Things on belts and in their piles keep a hidden node; `Conveyors` refills one batch per shape each
frame (only what is in view). Already before #91 the 1-pixel stop is under 60 fps with this crew:
for #95 (balance) or a speed ticket.

### The end of spec 06 (#98, 2026-12-08, end-of-spec crew with the quarry, 20 s each, 1920x1080)

`tools/bench.gd ... pit=1`: all 6 levels open, 2 lifts to the bottom, 5-7 belts (home and along the
levels, ~550-650 things riding them), 200 workers, slides, the crew spread over the levels. Average fps,
slowest 1 % of frames, scripts per frame:

| 4 px (1) | 3 px (0.75) | 2 px (0.5) | 1 px (0.25) | far 0.15 | far 0.054 | whole world (0.02) |
|---|---|---|---|---|---|---|
| 77, 43 ms, 11.2 ms | 73, 43 ms, 11.8 ms | 70, 45 ms, 12.2 ms | 106, 37 ms, 8.5 ms | 108, 36 ms | 103, 38 ms | 110, 36 ms |

The average is over 60 at every stop. Without the quarry the same crew now runs 100 (zoom 1) and 93 fps (0.5),
against 136 and 122 at #88: the levels, the walk and the base cost about a quarter, a running quarry another
quarter, nearly all of it scripts (drawing stays ~2 ms). The near stops are the tightest (raccoons drawn as
sprites with every animation). As at the end of spec 05, the slowest 1 % of frames (avalanches with ~1,700
things in the air) dip below 60.

## The product owner's own late game (#113, spec 07 step 1, 2026-12-08)

The spec 06 playtest found 10-12 fps late in the game, while the bench above measured 70-110. The bench
plays a crew it builds itself; the real game had grown things the bench never makes. Since #113 the bench
can play a real save (read only, never written back):

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools/hidden.ps1 --path . --disable-vsync --resolution 1920x1080 -s tools/bench.gd -- save=C:/saves/late.dat
```

with `fist=1` (the fist held on the face and moved along it) and `zooms=1` (stepping the zoom out and in
again and again). The PO's save is copied outside the repository and never committed (personal data).
It holds 24 smashers, 50 haulers, 4 bears, 5 golems, trucks, a digger, every level, two lifts and belts.

### What it was

| What | Cost per frame | Fix |
|---|---|---|
| **115,000 things lying** (56,000 on the ground, the rest on the levels): the crew knocks loose far more than is carried (spec 07 §1), and nothing ever stopped it | every node in the scene costs on every frame even when hidden: ~30 ms; every hauler looked through all of them for its next thing | at most `MountainRules.most_loose` (5,000) things loose; above it the ones lying longest that no hauler goes for are pressed at once (`Main.press_overflow`), down to 90 % so it does not happen every frame. A save with more presses the extra while loading, without making drawings (`GameSave.load_loose`) |
| **45,000 things waiting in the belt piles** (home pile 30,000, one level 11,000): the belts are the limit | walked thing by thing every frame (`Conveyors._place_things`): 50 ms; kept in the scene: ~17 ms | only the top 12 of a pile are looked at; everything on and at the belts waits outside the scene (`Conveyors._set_aside`), drawn in batches |
| Loose things' nodes in the scene | (part of the 30 ms above) | `Debris` never adds them to the scene; it frees them when it goes |
| Lying things in one list | every hauler's `claim` and `take` looked through all of them | one list per level (`claim`), the spots within reach (`take`), an order stamp keeps "oldest first" |
| **Zooming to the 1-pixel stop** | drawing ~17,000 mountain things at once: one frame of 0.7 s from the far view, 0.15 s from 0.5 | the columns in view are queued and drawn 6 ms a frame (`Mountain.FILL_USEC`); arriving from the far view the far picture shows until all are drawn (0.4-0.6 s in this save); leaving drops all drawings at once (`Mountain._drop_all`) |
| A thing's picture number | looked up by name in a list for every thing drawn | worked out per kind once (`ThingLook._picture_keys`) and per thing remembered in the grid (`MountainGrid.picture_key`) |
| `MountainGrid.depth` | 9 calls to `height` for every thing drawn | heights written out, stops once it touches air |
| Every raccoon set its rotation, position, frame, flip and offset every frame | each set reaches the renderer | only set when changed (`Gremlin._animate`) |
| A smasher with nothing in reach | searched its rows every frame | looks again every `Smasher.LOOK_AGAIN` (0.25 s) |

To find what costs, `_process` of every script was timed by hand into a static dictionary (as in #65)
and removed again; `off=` gave no clear answer because the cost was spread over the whole scene.

### Measured (PO's PC, 1920x1080 window, the PO's late save, 20 s each)

| | 4 px (1) | 3 px (0.75) | 2 px (0.5) | 1 px (0.25) | far 0.15 | far 0.054 |
|---|---|---|---|---|---|---|
| before #113 | 6 fps, scripts 150 ms | | 6 | 6 | | |
| after #113 | 86 fps, slowest 1 %: 24 ms | 81, 25 ms | 77, 26 ms | 59, 34 ms | 104, 22 ms | 99, 19 ms |

| | before | after |
|---|---|---|
| fist held, zoom 1 | 6 fps | 56 fps, worst frame 59 ms (one), slowest 1 %: 37 ms |
| fist held, zoom 0.5 | | 60 fps, worst 36 ms |
| zooming out and in again and again | worst frame 0.69 s | 67 fps, worst frame 46-51 ms |

The old bench setup (`gremlins=200 bigs=33 golems=21 trucks=8 diggers=4 catapults=3 pit=1`) runs 113 fps
at zoom 1 (77 at #98).

**Still under 60:** the fist held at zoom 1 (56) and the 1-pixel stop (59). What is left is spread over
the crew, flying things and the fist's puffs (one per thing it takes). Spec 07 step 4 (piles stop
growing: far fewer things in the air) and step 2 (calmer hits) cut exactly that; #124 measures again.

## The end of spec 07 (#124, 2026-12-13)

The PO's late save, 20 s each, 1920x1080, vsync off, other games closed. Average fps, worst frame, slowest 1 %:

| 4 px (1) | 3 px (0.75) | 2 px (0.5) | 1 px (0.25) | far 0.15 | far 0.054 |
|---|---|---|---|---|---|
| 100 fps, 26.6 ms, 21.7 ms | 87 fps, 68.8 ms, 28.9 ms | 84 fps, 29.7 ms, 25.9 ms | 61 fps, 37.8 ms, 34.3 ms | 131 fps, 22.0 ms, 17.1 ms | 122 fps, 20.2 ms, 17.2 ms |

| | before #124's fix | after (average, worst, slowest 1 %) |
|---|---|---|
| fist held, zoom 1 | 45 fps, worst 52 ms | 64 fps, 35.3 ms, 31.2 ms |
| fist held, zoom 0.5 | 58 fps, worst 47 ms | 68 fps, 33.2 ms, 31.1 ms |
| zooming out and in again and again | 69 fps, worst 55 ms | 69 fps, 44.0 ms, 39.3 ms |

The target of spec 07 §4 is met, with little to spare at the 1-pixel stop and with the fist at zoom 1.
Runs vary: zoom 0.75 gave 66 and 77 fps when run again (worst frames 37 and 34 ms; the 68.8 ms frame, with
neither punching nor zooming, did not come back).

What the fist cost (found by timing every `_process` and `_draw`, then the parts of a punch):

- `Mountain._cells_within` sorted the circle with a sorting function in GDScript, for every aim, punch and
  crew hit (~1.8 ms a frame). The engine sorts it now (`PackedVector3Array.sort`: distance, row, column, the
  same order), the last circle is kept, and `jolt` and `has_any` do not sort (`_cells_in_circle`).
- Rings worked out sine and cosine for every pixel on every frame (~100 rings under the fist): the
  directions are kept (`PixelDots._ring_of`). Chips are moved and drawn without a call for each.
- Nothing looks or plays differently. What is left is spread out: crew ~4 ms, flying things ~2, belts ~1,
  mountain ~1, rings and chips ~2.

**Close other games before measuring.** With World of Warcraft open in the background everything ran about a
third slower (zoom 0.25: 38 fps instead of 61). When numbers look bad, measure an older commit next to it.

## Golems (#147, 2026-12-14)

The PO's late save at zoom 1, 15 s, runs of both versions in turn: before #147 93 fps, slowest 1 % 20 ms; after it
102 fps, 15.6 ms. The gain is `MountainGrid.settle_step`, which no longer forgets every row's face when something
slides. Packing a bundle takes its things out of the pile's lists all at once (one by one took up to 9 ms).

## Belts at full length (#149, 2026-12-14)

`tools/bench.gd -- dug=1400 gremlins=200 warm=50 seconds=10`: everything bought, seven belts of about 58,000 px full of
things, 200 raccoons whose face keeps coming down. 1920x1080, vsync off. Average fps, slowest 1 %:

| | 4 px (1) | 3 px (0.75) | 2 px (0.5) | 1 px (0.25) | far 0.15 | far 0.054 |
|---|---|---|---|---|---|---|
| before the fixes below | 45 fps, 65 ms | | 42, 62 ms | 37, 66 ms | 87, 37 ms | 63, 44 ms |
| after, 26,000 things on the belts | 83 fps, 23 ms | 78, 22 ms | 72, 24 ms | 56, 34 ms | 107, 17 ms | 76, 22 ms |

- **The belts were not it:** `Belts.tick`, `Conveyors` and `Shaft` take about 1 ms together (2.5 ms from far away), and the same
  crew at column 100 was as slow. It was what the crew carries: see [crew.md](crew.md), "Only the top of a load".
- `Shaft`: posts are thinned out from far away (`post_every`), a full pile at a lift stop is not gone through every
  frame, the dug-out columns are not counted anew. `Bonks` works out each head once a frame.
- The 1-pixel stop stays at 56 in this worst case (a whole face falling); the PO's late save runs 157 fps at zoom 1 and
  106 there.

## A pit dug to the bottom (#150, 2026-12-14)

`tools/bench.gd -- dug=700 gremlins=200 warm=40 seconds=15`: everything bought, 13 faces, 16 belts (21,000-25,000
things on them), the pipe and both lifts running from the bottom. 1920x1080, vsync off. Average fps, slowest 1 %:

| | 4 px (1) | 2 px (0.5) | 1 px (0.25) | far 0.15 |
|---|---|---|---|---|
| `main` before #150 (7 faces), at the ground | 77 fps, 26 ms | | 56, 39 ms | |
| #150 at first, at the bottom | 63, 24 ms | | 51, 31 ms | 70, 22 ms (depth 8) |
| after the fixes below, at the bottom | 93, 20 ms | 90, 22 ms (depth 8) | 65 and 78, 28-37 ms | 104, 20 ms |
| the same, at the ground | 89, 23 ms | | 85, 26 ms | |

- **The junk pipe:** thousands of things are on their way up, each was moved and shown on its own every frame (about
  4 ms). Now one `BeltLane` per stop, and only what is in view is drawn (`Conveyors._place_stream`).
- **Lift loads and stops:** up to 408 things on a platform and 400 at each of 12 stops were nodes in the scene; now
  only the top ones are (`Shaft._place_things`).
- The first numbers were measured in a visible window, the fixed ones through `tools/hidden.ps1`.

## The skill tree (#151, 2026-12-14)

`tools/bench.gd -- gremlins=40 seconds=12 tree=1`: the tree is open, dragged without a break and zoomed every 30 frames.

| | average | slowest 1 % | scripts per frame |
|---|---|---|---|
| tree closed | 325-343 fps | 6.5-7.4 ms | 1.8 ms |
| before #151 (everything drawn every frame) | 90 fps | 20.3 ms | 9.2 ms |
| #151 | 280 fps | 9.0 ms | 2.0 ms |
| #151 with 40 nodes in every area (`treefill=40`) | 240 fps | 12.7 ms | 2.1 ms |
| the same with the crew of 200, vehicles | 118 fps (139 closed) | 21.8 ms (18.0 closed) | 6.1 ms |

Drawing all names again for a new zoom took 6 ms of scripts and a frame of 26 ms with 200 nodes; that is why each
node has its own canvases that only move.

## The end of spec 08 (#154, 2026-12-16)

Everything bought (every tree node, every machine level), 200 raccoons. 1920x1080, vsync off, through
`tools/hidden.ps1`, 15 s each. Average fps, worst frame, slowest 1 %, scripts per frame:

| | 4 px (1) | 3 px (0.75) | 2 px (0.5) | 1 px (0.25) | far 0.15 | far 0.054 |
|---|---|---|---|---|---|---|
| **pit dug to the bottom**, view at depth 12 (`dug=700 level=12 warm=40`; 13 faces, 16 belts, ~20,000 things on them) | 114, 19.5, 15.1, 7.4 ms | 111, 17.2, 15.4 | 111, 18.8, 16.8 | 96, 27.1, 20.2, 8.4 ms | 145, 15.0, 12.2 | 120, 19.9, 15.0 |
| **belts at full length**, view at the ground (`dug=1400 warm=50`; ~50,000 things on the belts) | 117, 20.5, 14.0 | | | 102, 30.1, 20.2 | | 99, 36.4, 24.7, 9.1 ms |

| At the bottom, zoom 1 | average, worst, slowest 1 % |
|---|---|
| the fist held and moved along the face (`fist=1`) | 87 fps, 30.6 ms, 22.3 ms |
| zooming out and in again and again (`zooms=1`) | 107 fps, 43.5 ms, 35.7 ms |

The spec 08 §5 target (60 fps with the pit dug to the bottom and the belts at full length) is met everywhere, with
room to spare; nothing needed fixing. The tightest stop is still the 1-pixel stop (most single things in view).

## Easy to read at the mountain (#182, 2026-12-21)

Same setups as at the end of spec 08, 200 raccoons, 1920x1080, vsync off, through `tools/hidden.ps1`, 15 s each. Average fps,
worst frame, slowest 1 %, scripts per frame:

| | 4 px (1) | 1 px (0.25) |
|---|---|---|
| pit dug to the bottom, depth 12 (`dug=700 level=12 warm=40`), the commit before #182 | 77, 33.8, 28.8, 10.8 ms | 67, 33.9, 31.9, 12.5 ms |
| the same with #182 | 82, 32.7, 26.4, 10.3 ms | 62, 44.0, 40.4, 13.5 ms |
| belts at full length, at the ground (`dug=1400 warm=50`), with #182 | 89, 28.3, 24.6, 9.8 ms | 67, 41.4, 33.1, 12.9 ms |

#182 itself costs nothing to speak of (the two rows above differ by run-to-run noise). Since #154 the scripts take about 3 ms
more a frame (7.4 → 10.3 ms at zoom 1): that came with #178-#181 (machines that grow, a crew that balances itself, the fist
that grabs), not with this step. Every stop still averages 60 fps or more; the 1-pixel stop is the tightest. #185's final
speed check should look at the scripts first.

## The end of spec 08b (#185, 2026-12-23)

Same setups as at the end of spec 08: everything bought, 200 raccoons, 1920x1080, vsync off, through `tools/hidden.ps1`,
15-20 s each. Average fps, slowest 1 %, scripts per frame:

| | 4 px (1) | 3 px (0.75) | 2 px (0.5) | 1 px (0.25) | far 0.15 | far 0.054 |
|---|---|---|---|---|---|---|
| pit dug to the bottom, depth 12 (`dug=700 level=12 warm=40`) | 86, 21 ms, 10.2 ms | 84, 22 ms, 10.4 ms | 82, 25 ms, 10.7 ms | 70, 30 ms, 12.2 ms | 108, 19 ms, 8.5 ms | 76, 27 ms, 11.9 ms |
| belts at full length (`dug=1400 warm=50`), another game open | 73, 27 ms | | | 63, 36 ms | | 82, 21 ms |

At the bottom, zoom 1: the fist held and moved along the face (`fist=1`) 74 fps, slowest 1 % 24 ms; zooming out and in
again and again (`zooms=1`, another game open) 71 fps, 41 ms.

- The target (60 fps, as at the end of spec 08) is met at every stop, with less room than then: the scripts take about
  3 ms more a frame (haulers digging, more chips and flying things, loads worked out more often). Timing every script
  showed no single hot spot; most of it is the crew's own work. Nothing was changed.
- A game running beside the bench costs a lot: with one open, runs of the same setup gave 54-68 fps; with World of
  Warcraft, 51-59 fps and single frames of 0.8 s. Close games before believing a low number.
- `DugMountain.late_game` had been stopping at 175 raccoons since #184 (the last groups cost more than the billion it
  had): it now refills before every purchase.

## The end of spec 08c (#217, 2026-12-28)

The setups of #185: everything bought, 200 raccoons, 1920x1080, vsync off, through `tools/hidden.ps1`, 15 s
each, no game running. Average fps, slowest 1 %, scripts per frame:

| | 4 px (1) | 3 px (0.75) | 2 px (0.5) | 1 px (0.25) | far 0.15 | far 0.054 |
|---|---|---|---|---|---|---|
| pit dug to the bottom, depth 12 (`dug=700 level=12 warm=40`) | 87, 26 ms, 10.2 ms | 90, 23 ms, 9.9 ms | 88, 24 ms, 10.1 ms | 76, 29 ms, 11.7 ms | 116, 18 ms, 7.9 ms | 102, 19 ms, 8.9 ms |
| belts at full length (`dug=1400 warm=50`) | 91, 22 ms, 9.8 ms | | | 76, 30 ms, 11.5 ms | | |

At the bottom, zoom 1, the fist held on the face (`fist=1`): 79 fps, slowest 1 % 25 ms. The product owner's
spec 08b save (58 raccoons): 142 fps, 121 with the fist.

- The target (60 fps) is met at every stop, with the same room as at the end of spec 08b or a little more.
  The slowest 1 % of frames are under 60, as before. Nothing was changed.
