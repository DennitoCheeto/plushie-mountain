# 03 — Removing feels great

Status: **DRAFT** (spec PR, waiting for the product owner).
Milestone: **M2**, built **before** the rest of [spec 02](02-the-first-bite.md) (bag, upgrades, raccoon,
zoom-out).

## 1. Goal

Playtest of the mountain: it looks massive, but pulling is slow, removing from the bottom does nothing ("static"),
the sound is weak and the picture is not satisfying. One question: **is removing things alone already fun for
five minutes?**

## 2. Things fall

- Pull something out and everything above it **drops into the gap**, with a bounce.
- Where the side gets too steep, things on top **slide and tumble down towards you**. One well chosen thing at
  the bottom can set off a small avalanche.
- Keep holding: whatever falls under the pointer is pulled next, so holding at the foot of the mountain gives a
  steady stream.
- What follows from this: there are **no more holes or tunnels**. You eat the mountain from its surface, and a
  buried treasure slowly comes down and out as you remove what is around it.
- Nothing is lost or created by falling. Only what you pull counts for the percentage.

## 3. Feedback when removing

Things squash and pop, a puff of fluff and dust, landing bounces, a small screen shake for big avalanches, and
the counter bumps when it rises.

## 4. Sound

- **Recorded sounds that are free to use (CC0)** instead of the ones made in code, listed in
  `docs/art/credits.md`.
- Several variations per material, so a stream of pulls doesn't sound like a machine gun.
- The pitch climbs a little during a streak; avalanches rumble and clatter.
- No music yet.

## 5. Look

Common to all three: things deeper inside are darker, so the mountain has depth; things vary more in size; Pip is
bigger; there is a real sky and background.

| Look | Idea |
|---|---|
| **A, Toy box** | Bright day, strong colours, thick dark outlines |
| **B, Lantern night** (recommended) | Night sky, the surface glows warm, the inside fades into darkness, treasures glint |
| **C, Storybook** | Soft paper-and-felt cut-outs with stitches, pale daylight |

These are rough still pictures of the direction, not final art.

![Look A](img/look-a.jpg)
![Look B](img/look-b.jpg)
![Look C](img/look-c.jpg)

Chosen look: **not decided yet**.

## 6. Acceptance criteria

- [ ] Removing a thing makes the things above it fall into the gap
- [ ] A side that is too steep slides down, and afterwards nothing floats
- [ ] Holding the mouse still pulls whatever falls under the pointer next
- [ ] The percentage counts only pulled things, and no thing is lost or doubled by falling
- [ ] Pulling, landing and avalanches have their own sounds, with variations
- [ ] Pulling shows a pop and dust; a big avalanche shakes the screen a little
- [ ] The mountain is drawn in the chosen look
- [ ] 60 frames per second on the product owner's PC, also during the biggest avalanche

## 7. Build order

1. Falling, with a speed check first (moving many things at once is the technical risk).
2. Sound and feedback.
3. The chosen look.
4. Playtest. Only then the rest of spec 02.

## 8. Changes to spec 02

- "Leaves a hole" becomes "the things above fall in".
- "Buried things say why" stays for things inside the mountain.

## 9. Not in this spec

Bag, buttons, upgrades, raccoon, zoom-out, treasures, saving, music.

## 10. Playtest questions

1. Is pulling from the bottom fun? Do you look for the spot that brings down the most?
2. Is it fast enough?
3. Which sounds are good, which annoy after a few minutes?
4. Does the mountain look satisfying now?
