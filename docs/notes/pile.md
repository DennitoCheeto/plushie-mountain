# Pile physics and drawing

- A deep pile needs the solver settings in `project.godot` [physics]. With defaults, bottom things were squeezed
  through the floor and nothing ever slept. Re-measure calm share when changing count, size or masses.
- Never write `linear_velocity` every step (also not in `_integrate_forces`): writing wakes the body.
- Things are drawn as one baked mesh per sort (`ThingMesh`). Polygons plus outlines per thing ran at 39 fps with
  400 things; meshes run at 400+ fps. 2D MSAA is not supported by the GL Compatibility renderer.
- Collision boxes are smaller than the drawings, so things overlap and can hide each other.
