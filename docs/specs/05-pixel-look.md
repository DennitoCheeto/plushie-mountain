# 05 — Pixel look, raccoons and the base

Status: **DRAFT** (waiting for the product owner).
Milestone: **M3 polish**, before the machine age. Based on vision revision 5. Builds on [spec 04](04-going-big.md):
everything it built stays; this spec changes **how it looks and moves**, not how it plays.

![The dusk junkyard: the base on the left, the crew in the middle, the mountain on the right](img/05-scene.png)

## 1. Goal

One question: **does it look like a real game now?**

Why: after spec 04 the product owner said the game "looks like a college project" and the menus "look like an
html file". Shapes drawn in code have a quality ceiling that a new style cannot fix. Pixel art samples were
liked "way better", and the raccoon crew "way cooler" than the gremlins.

The product owner's hard rule for this spec: **the animations need to work.** A still picture that looks good
is not enough; everything must move well in the real game.

## 2. What changes for the player

1. The whole game is **pixel art** in one palette, at dusk: a purple-orange sky, a low sun, far junk heaps,
   a crane with a hanging magnet, power lines.
2. The crew are **raccoons** instead of glowing gremlins. Each kind wears its own colour, so the crew stays
   readable (§4).
3. The mountain is a **junk mountain** you can read: fridges, tyres, TVs, barrels, boxes, cups, ducks,
   teddies, stacked and darker deeper inside, with a lit edge where the crew digs.
4. The base is **built from junk** (§6): a bathtub den, trash-can bunks, a fridge tower, a car crusher, a
   garage, a crooked factory, a Ferris wheel made of a bike wheel.
5. Every worker, vehicle and building is **animated** (§7).
6. **Zoom goes in steps** (§3) with a quick slide between them, so the pixels always stay even and sharp.
7. The menus and buttons are **pixel style** with icons and red badges (§9).

Nothing about the rules, prices, the tree, saving or balance changes. A save from spec 04 keeps working.

## 3. Pixel rules (how it stays sharp)

- **One palette:** Endesga 32 ("B Dusk Junkyard", picked 2026-12-04). Every sprite uses only its 32 colours.
- **Whole pixels only.** At the closest zoom one art pixel is 4×4 screen pixels on a 1920×1080 screen.
  The zoom steps are **4, 3, 2 and 1** screen pixels per art pixel. A step is a short slide (about 0.2 s),
  never a blurry in-between at rest.
- **Further out** than step 1, single pixels can't hold a raccoon any more. Then the game uses its far view,
  as today: each worker is a small dot in its kind's colour, buildings and vehicles are small simple pictures,
  and the far mountain is one pixel per spot. Zooming all the way out still shows the base, the road and the
  whole mountain on one screen.
- **Other screen sizes:** the game picks the biggest whole step that fits; any leftover edge is filled with
  the background, never stretched.
- **No white glow blobs.** Light is drawn into the sprites (lit windows, fire, headlights, a lit dig edge).
- **Clear silhouettes:** every worker kind and vehicle is recognisable from its outline alone.
- **Lanes** keep a big crew readable: vehicles in front, raccoons in the middle, bears and golems at the back.
- Things deeper in the mountain are drawn darker; the edge being dug is lit.

## 4. The crew

![The crew: hauler, smasher with drill, builder, daredevil and the bear](img/05-crew.png)

| Kind (game rules unchanged) | Now | Look |
|---|---|---|
| Hauler | raccoon | orange vest, carries the thing in front of it |
| Smasher | raccoon | teal shirt, yellow mining helmet; its tool grows with the tree (mallet, big mallet, pickaxe, drill) |
| Builder | raccoon | hot-pink bandana, hammer and plank |
| Daredevil (catapult) | raccoon | red suit, blue goggles |
| Big gremlin | **bear** | brown bear in purple overalls with bib and straps, front view, round ears |
| Junk golem | junk golem | stays: a green junk robot with tyre shoulders and a chimney |

- Faces **look at the player**: two dark mask patches, big eyes, a white muzzle. Front-facing faces read
  best at this size (lesson from the samples).
- Raccoons are about 16-20 pixels tall, the bear about three times that.
- The names in the game change with them: "Big gremlin" becomes **"Bear"**, "Gremlin flats" becomes the
  **"Fridge tower"**, and so on. Menu texts, tree node names and find texts are reworded; the numbers stay.

## 5. The vehicles

![Truck, digger, catapult and golem](img/05-machines.png)

- **Truck:** blue cab, grey corrugated bed, a raccoon driver at the wheel, exhaust puffs.
- **Digger:** orange, on tracks, a raccoon in the cab, a long arm with a bucket.
- **Catapult:** a wooden frame on wagon wheels, the daredevil raccoon in the bucket.
- **Carts:** small wooden handcarts pushed by haulers.

## 6. The base: all built from junk

![Every building of the base, and the builders putting one up](img/05-buildings.png)

Each building of spec 04 gets a junk-built pixel version. Same spot in the base, same rules.

| Spec 04 building | Pixel version | Era |
|---|---|---|
| Tent (and More tents) | **Den**: an upturned bathtub with gold claw feet on cardboard walls, round lit window, stovepipe | 1 |
| Hand-cranked press | **Press**: a small corrugated box with a crank | 1 |
| Campfire | **Oil-drum fire** | 1 |
| Woodpile | **Woodpile** of logs | 1 |
| Bunk huts | **Trash-can bunks**: stacked trash cans with a ladder, "Z z" when idle | 1-2 |
| Bigger press | **Car crusher**: a hydraulic press squashing a car, hazard stripes | 1-2 |
| Workshop | **Garage**: rusty roof, roll-up door half open, sparks inside, stacked tyres | 2 |
| Sorting table | **Conveyor sorting table** with things on top and three coloured bins | 2 |
| Lanterns along the road | **String lights** between poles | 2 |
| Shrine garden (statues) | **Trophy museum**: the finds on pedestals inside, a diamond on the roof | 1-3 |
| Factory | **Crooked factory**: stacked boxes, lit windows, a gear and a red chimney | 3 |
| Gremlin flats | **Fridge tower**: fridges and washing machines stacked, with ladder and flag (room up to 200) | 3 |
| Junk furnace | **Boiler furnace**: a red boiler with a gauge and an open fire mouth | 3 |
| Gremlin fair | **Fair**: a Ferris wheel made of a bike wheel with tin-can gondolas, a ticket booth | 3 |

- While the builders work, a building shows **scaffolding** and grows from the bottom in steps
  (a quarter, half, three quarters, done), as in the picture.
- The finds keep their pedestals, now inside or in front of the museum, and the builders still worship them.

## 7. Animation (the hard requirement)

![The animation sample: furnace, car crusher, Ferris wheel, fire, a builder, a smasher and a hauler](img/05-animation.gif)

**How it works.** Every animation is a short strip of hand-placed pictures (frames), like a flip book: a
hauler's walk is 4 pictures, a smasher's hit is 3 (wind up, hit, rest). The game shows them one after another
about **8-10 times a second**. What a raccoon is doing in the game (walking, hitting, carrying, flying after a
bonk) picks which strip plays, so the picture always matches the action. On top of the frames, a little
**squash and stretch** (a landing raccoon squishes, a hit thing jumps) makes it feel alive. All frames come out
of the same drawing tool as the stills, so they always match.

**Every one of these must move in the real game:**

| Who | Animations |
|---|---|
| Hauler | walk, walk carrying (the thing bobs), drop off at the press, push a cart |
| Smasher | walk, swing (wind up, hit, rest) for each tool; the drill shakes and sparks |
| Builder | run with a plank, hammer (sparks), the little lives: stroll, sit by the fire, wave, carry a plank |
| All raccoons | bonk (fly, tumble, land with a squish, get up), cheer (clock), worship (bow, dance), idle blink |
| Bear | heavy walk (the ground shakes), a two-handed overhead smash |
| Golem | stomp (one leg up, slam, dust ring), chimney smoke, blinking eyes |
| Daredevil | sits in the bucket, flies with arms out, lands, runs back |
| Truck | wheels turn, the bed bounces, exhaust puffs, honk, the bed tips up into the press |
| Digger | tracks roll, the arm swings down, scoops, lifts and empties |
| Catapult | the arm winds back, flings, wobbles |
| Buildings | fire flicker (drum fire, furnace), smoke from chimneys, the crusher squashing in a loop when things arrive, the Ferris wheel turning, string lights blinking, garage sparks, lit windows, "Z z" over the bunks |
| Things | a hit thing jumps, falling things tumble, a heavy thing shakes, a find sparkles |

**Proof, not only stills.** From the first step on, each PR that adds animations comes with a short clip
**recorded from the real game** (Godot can write its frames to a video), so the product owner can watch it in
the PR without playing. The milestone playtest is still the real acceptance.

## 8. The mountain and the background

- The mountain is made of **readable junk**: about 30 kinds of small things (cups, books, ducks, teddies, cans,
  shoes, boxes) and big ones (fridges, TVs, tyres, barrels). Heavy things (suitcases, armchairs) and the
  grandfather clock get their own bigger sprites.
- Each spot of the mountain is about 10×10 art pixels. Deeper rows are darker; the dug edge is lit.
- The background stays as in the samples (the product owner **loves** it): dithered dusk sky with stars,
  a low sun, far junk heaps and hills, a construction crane with a hanging magnet, power poles and wires.
- The ground is a dark reddish dirt strip with the road on it.

## 9. Menus and the screen

- Top left: **diamonds and diamonds per second** ("12,480 +4/s") and "Statues 3 / 20", on dark pixel panels.
- Top right: **Crew, Tree, Vehicles** buttons, each with an icon; a **red badge** shows how many things you
  can buy there right now.
- A pixel font everywhere (made in the same tool, so no font licence is needed).
- The three menus, the skill tree map, cards and the settings corner get pixel frames, icons and the palette.
  Their layout and behaviour stay as they are.
- "+120" with a diamond floats up where diamonds are made.

## 10. How the art is made

- **Claude makes every sprite.** The product owner doesn't draw.
- A drawing tool in `tools/` (a script, like the sample tool) draws every sprite, frame and font letter pixel by
  pixel and writes them as **PNG sprite sheets** into the repo. Godot loads those PNGs (no smoothing).
- The PNGs can be opened and touched up in **Pixelorama** (free, open source). If one is touched up by hand,
  that sheet is marked as hand-edited so the tool doesn't overwrite it.
- Endesga 32 is listed in `docs/art/credits.md`.
- The old shape drawing (glow, blob shader, felt look) is removed once nothing uses it.

## 11. Speed

Pictures are cheaper to draw than today's shapes, but 200 animated raccoons, vehicles and a mountain of sprites
must still run smoothly. The speed check of spec 04 is run again (§14, step 1).

## 12. Acceptance criteria

- [ ] Every worker, vehicle, building, thing, the background and the menus are pixel art in the Endesga 32
      palette; no shape-drawn or glowing look is left
- [ ] Haulers, smashers, builders and the daredevil are raccoons, the big worker is a bear, the golem a junk
      golem; each kind has its own colour and can be told apart at the closest zoom
- [ ] Every animation in §7 plays in the game and matches what the worker or machine is doing
- [ ] Zoom moves in steps of 4, 3, 2 and 1 pixels, then the far view; at rest every art pixel is an even
      square of screen pixels; zoomed all the way out the base and the whole mountain still fit
- [ ] Vehicles drive in front, raccoons in the middle, bears and golems at the back
- [ ] Every building of §6 is drawn as its junk version and goes up with scaffolding in steps
- [ ] The menus use pixel frames, icons and the pixel font; the menu buttons show a badge with what can be bought
- [ ] All names in the game say raccoon, bear, fridge tower and so on; no "gremlin" is left on screen
- [ ] A save from spec 04 loads and continues exactly where it was (save, reload and compare test)
- [ ] 60 frames per second on the product owner's PC with 200 workers, vehicles and a slide, at every zoom step

## 13. What stays

The rules, prices, the tree, finds and statues, the balance check, saving, sounds and every acceptance
criterion of spec 04. Tests that check behaviour stay; tests that check how something is drawn are updated.

## 14. Build order

The product owner playtests only at the end of the spec. Each step's PR shows a clip from the real game (§7).

1. **Pixel base and speed check:** the drawing tool, the palette, whole-pixel zoom steps, and 200 animated
   raccoons (placeholders allowed) on a pixel mountain at 60 fps. If that is out of reach, we say so before
   drawing more.
2. **The mountain and the background:** the junk sprites, darkening, lit edge, the dusk sky, heaps, crane.
3. **The raccoon crew:** hauler, smasher with every tool, builder, daredevil, with all their animations,
   including bonk, cheer and worship. The far view's dots.
4. **Bear and golem.**
5. **Vehicles:** carts, truck, digger, catapult and their animations.
6. **The base:** every building of §6, scaffolding steps, the building animations, the museum.
7. **Menus and screen:** pixel font, panels, icons, badges, the tree map; the new names.
8. **Clean-up:** remove the old shape drawing, run the speed check again.

## 15. Not in this spec

A day and night cycle (wanted "at some point"), new kinds, vehicles or buildings, the machine age, recorded
sounds (#26), music, new balance. Each of these waits for its own spec.

## 16. Decisions (product owner, 2026-12-04)

- Pixel art for the whole game, because shape-drawn art looks amateur.
- Palette B "Dusk Junkyard" (Endesga 32), out of three samples.
- Raccoons instead of gremlins, gear colour per kind; the big worker is a bear in purple overalls; the golem stays.
- The base is built from junk (den, trash-can bunks, fridge tower, car crusher, garage, factory, sorting table,
  boiler furnace, drum fire, woodpile, string lights, museum, fair): "take your suggestion".
- Keep the junkyard background.
- Zoom in steps, not smooth, so pixels stay even.
- Claude draws every sprite; Pixelorama is the free editor; no bought art or paid AI tools.
- The animations need to work: a hard requirement.

## 17. Playtest questions

1. Does it look like a real game now? Anything that still looks cheap?
2. Can you tell every kind of worker apart, even in a big crowd?
3. Which animation is the best? Which looks stiff or wrong?
4. Do the zoom steps feel fine, or do you miss the smooth zoom?
5. Is the base fun to look at? Is anything hard to recognise?
6. Do the menus feel like part of the game now?
