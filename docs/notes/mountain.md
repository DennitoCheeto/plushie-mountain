# The mountain

- `MountainGrid` is the truth: **every column is a stack of thing ids**, so nothing can float and there are no
  holes. An id is the thing's first cell; its sort, tint, tilt and nudge follow from it (`ThingLook`).
  **Saving needs the stacks.** Columns below 0 are the empty ground in front (`apron`).
- Removing drops what lay above. A column more than `max_step` above a neighbour slides, in waves
  (`slide_seconds`); the steeper, the more things per wave. With one thing per wave, fast digging outran the
  slides and left cliffs standing.
- The untouched face is partly at the limit (`critical_percent`), so digging sets things sliding. One removal at
  the face: median 8 slides, 90th percentile 25, most 33.
- Reachable = touches open space on one of four sides. Only those can be removed, so **one hit drops only the
  few things above a surface cell**; about 40 things move at once at most. Big avalanches need something that
  takes a lot at once (the catapult, #29).
- Drawing: one `MeshInstance2D` per thing in view (about 1000), which simply moves when it falls; four layers
  hide the row order. `ShadowWall` draws the dark behind buried things. Nothing outside the view is drawn.
- The view is fixed. The Z preview (look further) was removed: 10,000 separate things run at only 40 fps. A
  real zoom-out needs a coarser drawing for the far part (one picture per block or column).
- **Measured** on the product owner's PC (RTX 4080 SUPER, 1920x1080, vsync off): 360-410 fps average with
  slides running, worst frame 11 ms. Synthetic: 1500 things all moving, 217 fps. A weaker PC was not measured.
- Pull time, slide limits, gravity and sizes are in `data/mountain_rules.tres`.
