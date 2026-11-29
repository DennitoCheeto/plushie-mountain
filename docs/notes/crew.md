# The crew and the look

- `Gremlin` (src/crew) is only the look: glow, gel shader, squash spring, blinking face, tool in the hand.
  A job is a subclass that overrides `_act` and `_draw_tool_shape`. Ported from the judge-only test scene.
- `Smasher`: walk, wind up, leap, strike, hop back. It aims at a row (`reach_rows`) and takes what is at the
  front of that row *when the mallet lands*, so falling things never leave it hitting air. It stands just in
  front of the lowest row's front, so it follows the mountain as that recedes or slides out.
- Numbers are in `data/crew_rules.tres`: about one hit every 1.2 s, 2 things each.
- Knocked-loose things go to `Debris`: they fly, bounce and stay lying until a hauler takes them.
- The night look of the mountain is in `felt.gdshader` (`night`, `fade`), so it covers the mountain, the held
  thing and debris at once. `Backdrop` is the sky; `Glow` makes the additive lights; `Effects` the sparks.
- Screen shake moves `Main.world`; the interface stays still.
- Not done yet for a big crew: dimming the glow so that many gremlins don't burn to white (the test scene
  scaled it by `sqrt(9 / count)`), needed with hiring (#28).
- Measured on the product owner's PC with one smasher and the mouse held: 313 fps, worst frame 6 ms.

## Bonks

- `Bonks` checks each gremlin that can be bonked against things coming down on its head: loose pieces
  (`Debris.falling_at`) and things falling inside the mountain (`Mountain.falling_at`). Each thing gets one
  try (a meta flag on its drawing), so the chance does not depend on the frame rate.
- The flight, stars and getting up live in `Gremlin`, so haulers get them for free; a job resets itself in
  `_got_up`. Helmets (#28) should lower `bonk_chance` and `daze_seconds` per gremlin.
- Measured with one smasher and nobody at the mouse: 26 bonks in 5 minutes (headless, `--fixed-fps 60`).
- With 40 gremlins both checks run 40 times a frame; measure that during a big avalanche (#28).

## Hauling

- Every removed thing is in exactly one place: `Debris` (flying or lying), on a `Hauler`'s head, or counted
  in `Stock.arrived`. `test_06_hauling` checks that sum every frame. The percentage and the buttons come from
  `Stock` only, never from `MountainGrid.removed_count`.
- A hauler fetches the thing that has lain longest, fills up to `carry` and walks home (`home_x`). A bonk
  throws its load back into `Debris`.
- For #28: with several haulers they would all walk to the same oldest thing, so each needs to claim its
  target. Carts raise `carry` per hauler. Thousands of lying things have not been speed-tested.
- Measured with one smasher and one hauler, nobody at the mouse, 90 s: 108 things loose, 93 home, 12 bonks.
