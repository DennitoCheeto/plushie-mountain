# 01 — Digging toy

Status: **DRAFT** (spec PR, waiting for the product owner).
Milestone: **M1**. Based on vision §4, §7.1 and §10.

## 1. Goal

Two questions: **does digging feel good, and which way of digging feels best?**

## 2. What the player experiences

1. The game starts on one pile of mixed lost things, seen from the side, filling most of the screen.
2. Pip stands next to the pile and shows pictures of **3 wanted things** hidden inside.
3. Four ways to dig, switched with keys **1-4** or by clicking the tool bar:

| Key | Tool | How it works (hold left mouse button) |
|-----|------|----------------------------------------|
| 1 | **Grab** | pick up one thing, drag it, fling it |
| 2 | **Scoop** | lift a handful at once and drop it elsewhere |
| 3 | **Brush** | sweep things aside along the mouse movement |
| 4 | **Blow** | a gust pushes light things away; heavy things barely move |

4. When you see a wanted thing (even partly), **click it**: it flies to Pip with a happy pop, confetti and a short
   line.
5. After all 3: a small celebration, then **"New pile"**.
6. **R** makes a new pile at any time. **Esc** quits. **F11** switches fullscreen.

## 3. The pile

- About **400 things** (number lives in data), around 15 kinds: socks, buttons, mittens, keys, spoons, balls,
  books, toy cars and so on. Placeholder art drawn in code, felt style.
- Three materials with different weight and sound: **soft** (cloth), **wood**, **metal**.
- Things fall, slide and settle; digging below causes small avalanches. Nothing can leave the screen for good.
- Wanted things start buried, not visible at the surface.
- **Hint:** if nothing is found for 60 seconds, one wanted thing's spot twinkles.

## 4. Acceptance criteria

- [ ] A new pile settles and stays calm (no endless jittering)
- [ ] Each of the four tools moves things in its own way, and the active tool is clearly shown
- [ ] Wanted things start hidden and are shown as pictures next to Pip
- [ ] Clicking a visible wanted thing collects it; clicking a covered one does not
- [ ] Collecting all three ends the round and offers a new pile
- [ ] Moving soft, wood and metal things sounds different, and never turns into noise
- [ ] The hint appears after 60 seconds without a find
- [ ] 60 frames per second with 400 things on the product owner's PC (shown in a corner readout, key F3)

## 5. Not in this spec

Upgrades, rewards, helpers, village, saving, story, final art, music, menus.

## 6. Playtest questions

1. Which tool did you enjoy most? Which would you throw out?
2. Did you get the "THERE it is!" feeling?
3. Too easy or too hard to find things?
4. Would you play a second pile just for fun?
5. Do you like the felt look?

## 7. Risk

Hundreds of physical objects can be slow or jittery. If 400 don't run smoothly, we use fewer, bigger things and
say so in the playtest notes.
