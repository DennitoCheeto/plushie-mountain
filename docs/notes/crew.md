# The crew and the look

- `Gremlin` (src/crew) is only the look: glow, gel shader, squash spring, blinking face, tool in the hand.
  A job is a subclass that overrides `_act` and `_draw_tool_shape`. Ported from the judge-only test scene.
- `Smasher`: walk, wind up, leap, strike, hop back. It aims at a row (`reach_rows`) and takes what is at the
  front of that row *when the mallet lands*, so falling things never leave it hitting air. It stands just in
  front of the lowest row's front, so it follows the mountain as that recedes or slides out.
- Numbers are in `data/crew_rules.tres`: about one hit every 1.2 s, 2 things each.
- Knocked-loose things go to `Debris` (fly, bounce, fade). Haulers replace that in #27.
- The night look of the mountain is in `felt.gdshader` (`night`, `fade`), so it covers the mountain, the held
  thing and debris at once. `Backdrop` is the sky; `Glow` makes the additive lights; `Effects` the sparks.
- Screen shake moves `Main.world`; the interface stays still.
- Not done yet for a big crew: dimming the glow so that many gremlins don't burn to white (the test scene
  scaled it by `sqrt(9 / count)`), needed with hiring (#28).
- Measured on the product owner's PC with one smasher and the mouse held: 313 fps, worst frame 6 ms.
