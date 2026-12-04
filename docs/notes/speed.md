# Speed (#44, spec 04 step 1)

## How to measure

`tools/bench.gd` plays the game with a big crew, every upgrade bought and a slide kept going, the view
following the face of the mountain. Run it with a window and vsync off (headless measures only the scripts):

```
Godot_v4.7.2-stable_win64_console.exe --path . --disable-vsync -s tools/bench.gd -- gremlins=200 zoom=0.3 seconds=10
```

Options: `gremlins`, `zoom`, `seconds`, `shot=<png path>`, `invisible=debris,effects,mountain` (hide a part to
see what it costs), `off=bonks,effects` (stop a part's scripts). The random numbers are seeded, so runs compare;
look at the slowest 1 % of frames, not only the average. Six smashers for every four haulers, all with drills,
is far harsher than real play.

Since #52 the bench buys every node of the tree (all eras) and takes `bigs`, `golems`, `trucks` and
`diggers` (big kinds count in `gremlins`). The crew the balance check ends spec 04 with:
`gremlins=200 bigs=33 golems=21 trucks=8 diggers=4`.

## Measured (product owner's PC, RTX 4080 SUPER, 1920x1080 window, 2026-11-30)

| Crew | Zoom 1 | Zoom 0.6 | Zoom 0.3 | Zoom 0.1 |
|------|--------|----------|----------|----------|
| 40 before #44 | 78 fps | | | |
| 200 before #44 | 15 fps | | | |
| 40 | 248 fps, slowest 1 %: 5 ms | 220 | 224 | 369 |
| 200 | 104 fps, slowest 1 %: 13 ms | 83, 18 ms | 71, 19 ms | 154, 12 ms |
| end of spec 04, every node (#52) | 46 fps, scripts 42 ms | 41 | 41 | 67 |

The last row is under 60: the cost grows with what era-3 smashers knock loose (about 1,300 things in the
air, 2,000 lying); freezing the smashers gives 95 fps, the vehicles cost nothing measurable. Being fixed
in #65.

## What made it slow, and the fix

- **Draw calls.** Every shape drawn on its own is a draw call. A gremlin's face, tool and helmet were drawn
  shape by shape (about 40 calls a gremlin): 16,000 calls a frame with 200. `Pen` now draws them into one mesh
  each, shared by every gremlin that looks the same (`Gremlin.shared_mesh`).
- **Things.** Every thing in the mountain, and every loose thing, was a `MeshInstance2D` (one call each).
  `ThingBatch` (a `MultiMeshInstance2D`) now draws all things of one shape at once; the mountain has one per
  shape and layer, `Debris` one per shape for flying and lying things. Carried things are still single nodes.
- **Sparks.** Lines and arcs are not batched; sparks and rings are now soft textures drawn as rectangles,
  all in one batch. A big crew makes fewer sparks per hit.
- **Lights.** All gremlin lights are drawn on `Gremlin.LIGHT_Z`, so they come one after another and batch.
  What is behind them (sky, ground, mountain, home) is on `Main.BEHIND_LIGHTS_Z`.
- **Bonks** checked every head against every falling thing (~10 ms with 200). Heads are now sorted into
  strips of the ground first.
- **Moving the view** only touches the columns and rows at the edges that moved; a column change only
  recomputes things that changed cell (`Mountain.Drawn.cell`).

## Zoom levels (`Main`)

| Zoom | Mountain | Gremlins |
|------|----------|----------|
| from 0.5 | thing by thing | in full |
| 0.3 to 0.5 | thing by thing | body and helmet (face and tool are a few pixels) |
| below 0.3 | `FarMountain`: one pixel per cell, a shader draws lumps | glowing dots |

- `FarMountain` is painted the first time it is shown (about a tenth of a second), then only changed columns.
- Zoomed out, the mountain has no single things, so things falling inside it cannot bonk anyone.

## Left for later

- Carried things are one draw call each (~300 with 80 haulers).
- A gremlin's body has its own shader material (tint, wobble), so 200 bodies are 200 calls.
- The far picture's lumps look like dots at 0.3; the switch is visible. Not changed in #45: ask the PO first.
