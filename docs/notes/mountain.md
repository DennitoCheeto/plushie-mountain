# The mountain

- `MountainGrid` is the truth: one thing per cell, one byte per cell for "removed". What lies in a cell (sort,
  tilt, tint) comes from a hash, so nothing else is stored. **Saving only needs the removed cells.**
- Reachable = touches open space on one of four sides. Holes are always connected to the outside, because only
  reachable things can be removed.
- Drawing: blocks of 8x8 cells, each baked into one mesh. Only blocks in view exist; removing redraws the block
  and its neighbours (about 1 ms). Below `simple_zoom`, shading and outlines are left out.
- The shadow squares are drawn only behind buried things. Behind edge things and in holes there is sky:
  black squares in the holes looked broken.
- `Main.zoom` moves the camera and tells `Mountain` what is visible. The Z key (look further) is only a preview
  until the real zoom-out (#17).
- **Measured** on the product owner's PC (high-end gaming PC, 1920x1080, vsync off): 330+ fps average up close
  (20 blocks, 400k triangle corners) and zoomed out to 0.35 (150 blocks, 700k corners), also while removing
  ten things a second. Single frames of 12-23 ms occur even when idle. A weaker PC was not measured.
- Pulling back much further than 0.35 needs a coarser drawing (one picture per block); every cell is still
  drawn now.
