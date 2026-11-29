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
- A big crew is dimmed together: `Main` sets each gremlin's `brightness` to `min(1, sqrt(9 / count))`.
  Each hit shakes the screen by `3.5 / sqrt(smashers)`, so twenty smashers don't shake it non-stop.
- Measured on the product owner's PC with one smasher and the mouse held: 313 fps, worst frame 6 ms.

## Bonks

- `Bonks` checks each gremlin that can be bonked against things coming down on its head: loose pieces
  (`Debris.falling_at`) and things falling inside the mountain (`Mountain.falling_at`). Each thing gets one
  try (a meta flag on its drawing), so the chance does not depend on the frame rate.
- The flight, stars and getting up live in `Gremlin`, so haulers get them for free; a job resets itself in
  `_got_up`. Helmets are crew-wide: `Bonks.chance()` and `daze_seconds()` multiply the base numbers by
  the helmet factors.
- Measured with one smasher and nobody at the mouse: 26 bonks in 5 minutes (headless, `--fixed-fps 60`).

## Hauling

- Every removed thing is in exactly one place: `Debris` (flying or lying), on a `Hauler`'s head, or counted
  in `Stock.arrived`. `test_06_hauling` checks that sum every frame. The percentage and the buttons come from
  `Stock` only, never from `MountainGrid.removed_count`.
- A hauler fetches the thing that has lain longest, fills up to `carry` and walks home (`home_x`). A bonk
  throws its load back into `Debris`.
- Each hauler claims the thing it walks to (`Debris.claim`, a meta on the drawing), so a crowd of haulers
  spreads out. A full or bonked hauler releases its claim; picking a thing up or throwing it clears it.
- A big pile is cheap: the ground is split into 24 px spots and only the 4 oldest things per spot are drawn;
  the others are hidden underneath and show again when the top is carried off. Without this, 2000 lying
  things halved the frame rate (every thing is its own draw call).
- Measured with one smasher and one hauler, nobody at the mouse, 90 s: 108 things loose, 93 home, 12 bonks.

## The shop (#28)

- `Upgrades` (src/shop) is the pure logic: levels, prices, `buy(item, stock)` and what each level does
  (`bonk_factor`, `tool_time_factor`, `things_per_hit`, `carry`, `pull_factor`, `fist_radius`). Numbers are in
  `data/shop_rules.tres`; in each list the first entry is level 1. Base numbers stay in `crew_rules.tres`.
- Every gremlin holds the same `Upgrades` as `gear` and redraws its helmet, tool or cart itself when the
  level changes, so hires made later get the current gear for free.
- `ShopPanel` is one `Button` per purchase (keys 1-6 too); `Main.buy` hires a gremlin at the home door.
- Spending buttons never touches `Stock.arrived`, so the percentage still only goes up.
- Tools: level 0 is the little mallet, then big mallet, pickaxe, drill. "Can break heavier things" is #30.
- The fist punches loose everything reachable within `fist_radius` of the popped thing, nearest first, at
  most `fist_most`. The ring around the pointer shows that reach.
- Measured on the product owner's PC, windowed, 40 gremlins with every upgrade, ~17 s: 145 fps (the
  screen's limit), worst frame 6.9 ms. A pile of 2000 lying things: 133 fps.
