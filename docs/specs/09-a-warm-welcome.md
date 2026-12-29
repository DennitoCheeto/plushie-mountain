# 09 — A warm welcome

Status: **choices made** (product owner, 2026-12-16: 1A, 2A but not in the middle of the screen, 3A Gus, 4A,
5B Junkpaw Mountain for now, 6C, 7A, 8A). Picked on 2026-12-24 from pictures: quest place A, button style 3 with a green main button.
The name stays Junkpaw Mountain (§14). Approved once the product owner merges the pull request.
Milestone: **M3 into M5** (vision §11: "Is it lovely?"). Builds on [spec 08](08-fair-work-and-depth.md): what §15
lists stays.
Updated 2026-12-24 for [spec 08b](08b-progress-not-fires.md).
Based on the [spec 07 playtest](../research/02-spec-07-playtest.md), points C (except C7 and C8) and F, and issue
#26 (recorded sounds). Written while the product owner playtests spec 08: what that playtest raises about the first
minutes, the Foreman or sound can still change this spec before it is approved.

## 1. Goal

One question: **can someone who has never seen the game start it, understand it, and feel at home in it?**

The first-time player at the spec 07 playtest needed the product owner beside them. Today the game:

| What you said | What the game does today |
|---|---|
| "Highlight each element step by step and explain it" (C1) | The Foreman says three lines at the start, then only talks when something new happens. Nothing on the screen is pointed at. |
| "Controls should be explained better" (C2) | Two lines of keys at the bottom left, always on, easy to miss. |
| "Quests from the Foreman" (C3) | The "Next" line names the next big step and its price, but it is a line of text, not a goal with a reward. |
| "The Foreman disappears" (C4) | A line moves on by itself after 9 seconds, and he hides while any menu is open. |
| "A book to re-read what he said" (C5) | What he said is gone once it is clicked away. |
| "A yellow hat and a name" (C6) | A white hard hat; he is called "The Foreman". |
| "Who are the red raccoons?" (C9) | The daredevil comes with each catapult; nothing introduces him. |
| "A back to base button" (C10) | Only the wheel and dragging move the view. |
| Title screen, game menu, options (F1-F3) | The game starts straight in the world. **Esc saves and quits at once.** Settings are a small corner with shake, Foreman on/off and "Start over". |
| Music and sounds (F4, F5, #26) | No music. Hits, a thud, a horn, a pop, a clock and a chime, all made in code. |

So this spec does three things: **a guided start** that teaches by doing, **a Foreman who leads the way** for the
whole game, and **a real game around it**: title screen, game menu, options, music and sounds.

## 2. What the player experiences

1. The game opens on a **title screen**: the logo, music, "Continue" or "New game", "Options", "Quit".
2. A new game starts with a **short tour**. The Foreman, now in a yellow hard hat and with a name, points at one
   thing at a time and lets you do it yourself: knock something loose, hire, see the diamonds come in.
3. After the tour he gives **quests**, one at a time, for the whole game: "Build the shaft". "Show me" opens the
   exact place. Finishing one gives a small reward and a cheer.
4. He **stays** until you have read him, and waits while a menu is open. His **book** keeps everything he said,
   the quests done, and a page of controls.
5. Pointing at any worker shows what it is: "Daredevil: flies with the catapult".
6. A **home button** brings the view back to the base.
7. **Esc opens the game menu** instead of quitting. **Options** has music and sound volume, fullscreen, screen
   shake, the Foreman and the tour.
8. **Cozy music** plays, and every hit, bonk, avalanche, delivery and purchase **sounds** right, without turning
   into noise with 200 raccoons.

## 3. Choices for the product owner

**Decided (product owner, 2026-12-16): 1A, 2A, 3A, 4A, 5B, 6C, 7A, 8A** (6C became 8-bit on 2026-12-29, §14), with three things to look at first: where
the quest sits, the button styles and the name (§14). The other options stay here for the record. ⭐ is what Claude recommended.

### Choice 1: how does the guided start work? (C1, C2)

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ Learn by doing | The screen dims except one thing. The Foreman says what it is and waits **until you do it** (hold the mouse on the mountain, open Crew, hire a hauler...). About 7 steps in the first 5 minutes. "Skip tour" always shows. | You learn with your hands. Nothing to read twice. |
| **B** Show and tell | The same spotlight, but you click "Next" through every part of the screen in about a minute, then you play. | Quick and complete, but you forget half of it. |
| **C** No tour | No spotlight. The quests (choice 2) teach from the first minute. | The least in the way; the first minutes are less clear. |

### Choice 2: what are the Foreman's quests? (C3)

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ The "Next" line becomes his quest | One goal at a time, where the "Next" line is today: the next big step, with "Show me" and a small diamond reward. One place to look. | Always one clear thing to work towards. |
| **B** Quests beside the "Next" line | The "Next" line stays. A separate quest card gives smaller tasks: "Hire 10 haulers", "Break your first fridge". | More to do, but two goals on screen at once. |
| **C** A quest board | Three quests at a time in his book; you pick which to do. | Freedom, but you have to open the book to see them. |

### Choice 3: the Foreman's name (C6)

His hat becomes **yellow** as you asked (white today on the left, yellow on the right). Only the name is open:

![The Foreman with a white and with a yellow hard hat](img/09-hat.png)

The crew's smashers already wear a hat of this yellow, so Gus is told apart by his moustache and clipboard.

| | Name |
|---|---|
| **A** ⭐ | **Gus** |
| **B** | **Rusty** |
| **C** | **Bandit** |
| **D** | **Mo** |
| **E** | A name of your own |

### Choice 4: the title screen (F1)

| | What it means |
|---|---|
| **A** ⭐ The mountain, alive | The real game runs behind the logo: your crew at work at the foot of the mountain, at dusk. It is your own save, so you see your own hole. |
| **B** Your base, alive | The base under the night sky. It grows as you play, so the title screen shows how far you got. |
| **C** No title screen | The game opens where you left off, as today. The game menu (Esc) has everything. |

### Choice 5: the name on the title screen

"Lost & Found" is already used by other games (vision §13).

| | What it means |
|---|---|
| **A** ⭐ Keep the working title for now | "Lost & Found Mountain" stays until the name is decided. Changing it later is one line. |
| **B** Pick a name now | Ideas: **Junkpaw Mountain**, **Mount Leftover**, **Bottom of the Pile**, **Raccoon Removal Co.**, or your own. Before it goes in, we search that no other game uses it. |

### Choice 6: the style of the music (F4)

The page plays a short sample of each.

| | What it means |
|---|---|
| **A** ⭐ Cozy chiptune | Soft square and triangle waves like an old console, slow and warm. Fits the pixel look. |
| **B** Music box | Bells and a soft marimba. Gentle, like a toy. |
| **C** Lo-fi | Slow warm chords and a quiet drum beat. Something to work along to. |
| **D** 8-bit (added 2026-12-29, picked) | The sound of an old console: square and triangle waves, noise drums, catchy tunes. |

### Choice 7: where does the music come from?

| | What it means |
|---|---|
| **A** ⭐ Written for the game | Claude writes the tunes as notes and the game plays them with its own sound maker, like the sounds today. One tune for the title and one per era, each a few minutes before it loops. First 3 short tunes for you to judge, then the rest. |
| **B** Free music by others | Tracks under the CC0 licence (free for anything, no credit needed, we list them anyway). Claude picks some, you listen and choose. Recorded instruments are possible, but it is hard to find tunes that fit together. |

### Choice 8: the sounds (F5, #26)

| | What it means |
|---|---|
| **A** ⭐ Recorded hits, made-in-code clicks | Real recordings (CC0) for the things you feel: hits on each material, bonks, avalanches, golem stomps, the press. Buttons and pops stay made in code. |
| **B** All made in code | As today, only more of them and better. Nothing from outside, but hits sound more like a game than like junk. |

## 4. The guided start

(Written for choice 1A.)

- **Only on a new game.** A spec 08b save skips it; options has "Play the tour again".
- **The steps**, each one a spotlight on one thing, his line, and the action that ends it:

| Step | Spotlight on | Ends when you |
|---|---|---|
| 1 | the mountain | hold the mouse on it until something comes loose |
| 2 | the counter | (it counts what arrived home: a line, then on by itself after you read it) |
| 3 | Crew | open the Crew menu |
| 4 | the hauler card | hire a hauler |
| 5 | the diamonds | the first load arrives and diamonds come in |
| 6 | the view | zoom with the wheel and move with the right mouse button |
| 7 | the first quest | click "Show me" |

- **Never stuck:** the game keeps running under the spotlight, a step that is already done is skipped (you hired a
  hauler before step 4), and "Skip tour" is always one click.
- **Controls** (C2) are taught in steps 1 and 6 and stay on a page of the book. The two lines of keys at the bottom
  become one short line ("Esc menu · B book · H home") that options can hide.

## 5. The Foreman leads the way

- **Where the quest sits:** not in the middle of the screen, and not as one more box to look at. The "Next" line under
  the counter goes away, and the red line under the flow bar stops repeating "Next: ..." (it only says what the limit
  is). The quest still names the same thing as the hint and the arrows (spec 08b: one voice). The message when
  something big comes down ("The grandfather clock is down!") no longer writes over another line.
  **Picked: place A** (product owner, 2026-12-24). In the pictures the red frame only marks the new box:

**Today**, with the "Next" line in the middle:

![Today's screen](img/09-quest-today.png)

**Place A** (picked), under the diamonds at the top left. That corner is free sky: it covers neither the crew nor the junk.

![Quest under the diamonds](img/09-quest-a.png)

**Place B**, at the bottom left where Gus walks in. It reads as his, but covers the crew at work and part of the keys.

![Quest at the bottom left](img/09-quest-b.png)

**Place C**, in the hint box's place at the top right, hint and quest in one box. One box fewer, but it covers junk.

![Quest at the top right](img/09-quest-c.png)

- **Quests** (written for choice 2A): the "Next" line becomes the Foreman's quest, with his face beside it. It names
  the next big step exactly as written in its menu ("Machines > Shaft"), its price and what it opens. "Show me"
  opens the place and marks the card or node. Done: a cheer, a small reward in diamonds (counted in the balance
  check, so the game is not shorter), and the next quest. The flow bar and the hints stay as they are.
- **He stays** (C4): a line waits until it is clicked or closed; it no longer moves on after 9 seconds. When a menu
  opens he waits, and when it closes he finishes what he was saying. He still never covers a button.
- **The book** (C5), key B and a button: every line he said, grouped by topic (start, crew, machines, eras, finds),
  the quests done, and the controls page. New pages are marked.
- **Yellow hat and a name** (C6): the hat of his picture is yellow, in the tree's Foreman too. His bubble says his
  name: "Gus, the Foreman" (choice 3).
- **Everyone has a name tag** (C9): pointing at a worker or machine for a moment shows its name and job in a small
  label: "Daredevil: flies with the catapult, not hired". When the first catapult is built, the Foreman introduces
  the daredevil.
- **Home** (C10): a house button (and key H) brings the view back to the base; a second press goes back to the
  mountain.

## 6. Title screen and game menu

(Written for choice 4A.)

- **Button style:** the title screen, the game menu and options get new buttons; the rest of the game's menus may
  follow later. **Picked: style 3, scrap metal plates, with the main button in the green of today's "go" button**
  (product owner, 2026-12-24). The main button is "Continue" ("New game" without a save); the others are plain metal,
  lighter under the mouse. The four that were compared:
  **1** today's frames, bigger · **2** wooden planks · **3** (picked) scrap metal plates, shown with the green main button
  · **4** taped cardboard.

![The game menu in the four styles](img/09-menus.png)

| | On the title screen |
|---|---|
| **1** | ![Title screen, style 1](img/09-title-1.png) |
| **2** | ![Title screen, style 2](img/09-title-2.png) |
| **3** (picked) | ![Title screen, style 3](img/09-title-3.png) |
| **4** | ![Title screen, style 4](img/09-title-4.png) |

These are mock-ups drawn over the real game; spacing and the logo are finished when built.
- **The title screen** shows the logo, "Continue" (or "New game" without a save), "New game", "Options", "Quit".
  Behind it the real game runs from the save, zoomed to the mountain's foot at dusk, without the buttons and
  numbers on top. No game, no save: a fresh mountain.
- **"New game"** with a save asks first, as "Start over" does today. "Start over" moves from the settings corner to
  here.
- **Esc** closes an open menu first (as today); with none open it opens the **game menu**: Continue, Options, The
  book, Title screen, Quit. **It never quits at once.** Quit saves first, as today.
- The settings corner at the bottom right becomes a "Menu" button that opens the game menu.
- The game keeps running behind the game menu, as behind every other menu.

## 7. Options

- **Sound:** music volume, sound volume, each 0-100 % with a preview sound; "Mute when the game is in the background".
- **Screen:** fullscreen or window (F11 stays), screen shake (the slider of today).
- **Help:** the Foreman on/off (as today), the keys line on/off, "Play the tour again".
- Options are kept in their **own file**, so "New game" keeps your volume.

## 8. Music

(Written for 8-bit music and choice 7A. It replaces lo-fi, 6C: asked for in the 08b playtest.)

- **8-bit:** the four voices of an old console: two square waves for the tune and its chords, a stepped triangle for
  the bass and noise for the drums. Each tune has its own tempo, sound, beat and form, so no two feel alike.
- **Made the way the frog project makes its songs:** every song is written as notes and chords in a script
  (`tools/sound/chiptune.js`), which turns it into a sound file that the game plays. A song always comes out the same.
- **A tune for the title and one per era** (three today; eras 4+ bring their own). Each runs a few minutes before it
  loops, so a loop is never noticed in an hour. It fades between eras.
- **First a listening test:** before the rest is written, the product owner hears 3 short tunes in the chosen style
  as files in a PR and says yes or no. It is the one quick look during this spec (as the tree pictures were in spec 08).
- Quiet under the sounds; it never drowns out a big crack or an avalanche.
- Written for the game and made in code, so nothing to list in the credits.

## 9. Sounds

(Written for choice 8A. Replaces #26.)

- **Recorded, CC0, listed in `docs/art/credits.md`:** hits on each material (soft, wood, metal, glass), bonks,
  small and big avalanches, a big thing cracking, a golem stomp, the press. Each with a few versions, picked at
  random with a slightly different pitch, so nothing repeats exactly.
- **Made in code:** buttons, buying, a quest done, diamonds coming in, the NEW pop, the lift's bell, a belt's hum.
- **Never noise:** however many raccoons work, at most a few sounds of one kind play at once, and far-away work is
  quieter (the sound gate of today grows for this). A test runs 200 raccoons and counts the voices.
- **Where you look:** sounds come from where they happen on the screen, left to right.

## 10. Saving

- Saved: the tour's step (or that it is done or skipped), the quests done, what is in the book and which pages are
  new.
- In the options file: volumes, fullscreen, shake, the Foreman, the keys line.
- **A spec 08b save loads:** the tour is skipped, quests that are already done count as done without a reward, the
  book starts with what happens from then on. The shake setting and "Foreman: on/off" move to the options file.
- Save, reload and compare tests as always.

## 11. Acceptance criteria

- [ ] The game opens on a title screen (choice 4); "Continue" loads the save, "New game" asks first when there is one
- [ ] A new game starts the tour (choice 1); every step ends as §4 says; "Skip tour" works at every step; a step that
      is already done is skipped
- [ ] An old save does not start the tour; options can play it again
- [ ] The product owner picked the quest's place and the button style from pictures before they were built
- [ ] There is always one quest (choice 2) until the last big step; "Show me" opens its place; finishing it gives the
      reward once
- [ ] The balance check counts quest rewards and still meets every target of spec 08b
- [ ] A line of the Foreman stays until clicked; he waits while a menu is open and finishes after; he covers no button
- [ ] The book shows every line said, the quests done and the controls, and survives save and reload
- [ ] The Foreman wears a yellow hat and is called by his name (choice 3) everywhere
- [ ] Pointing at any worker or machine shows its name and job; the daredevil is introduced with the first catapult
- [ ] The home button and H move the view to the base and back
- [ ] Esc never quits at once; the game menu has Continue, Options, The book, Title screen, Quit
- [ ] Options has music and sound volume, fullscreen, shake, the Foreman, the keys line and the tour; they are kept
      in their own file and survive "New game"
- [ ] Music plays on the title and in each era (choices 6, 7); the product owner accepted 3 tunes before the rest
- [ ] Every sound listed in §9 plays; with 200 raccoons at work no kind plays more than its limit at once
- [ ] Every recorded sound or track is in `docs/art/credits.md` with its source and licence
- [ ] A spec 08b save loads with nothing lost; save, reload and compare test
- [ ] Still 60 fps on the product owner's PC, with music and sounds playing and 200 raccoons

## 12. Build order

The product owner playtests at the end, ideally with a **first-time player** again. One quick look on the way: the
3 tunes (step 8). PRs with something new to see come with a clip, with sound to hear as a file.

The quick looks, each a few pictures or sounds to pick from: the quest's place (before step 6), the button styles
(before step 3), the 3 tunes (step 8) and the name check (any time).

1. **The Foreman stays:** lines wait, menus pause him, yellow hat, his name.
2. **Name tags** and the daredevil's introduction; the home button.
3. **The game menu and options:** Esc, the options file, old saves' settings moved.
4. **The title screen.**
5. **The book.**
6. **Quests:** the "Next" line becomes his quest; rewards in the balance check.
7. **The tour.**
8. **Music:** 3 tunes for the listening test, then the rest.
9. **Sounds:** recorded hits and the limits (closes #26).
10. **Final check:** old saves, speed with sound, all criteria.

## 13. Not in this spec

- **Spec 10:** the village, decorations and the Foreman's own house (E, C7).
- A logo beyond the name in the pixel font: the title screen says "Junkpaw Mountain" (§14).
- Eras 4, 5, 6 and beyond; the machine age; the story and the ending.
- Vision §10: Steam, translations, controller support and the rest stay out.

## 14. Decisions (product owner, 2026-12-16)

- **1A** learn by doing; **3A** the Foreman is called Gus; **4A** the mountain, alive, behind the title; **6C** lo-fi
  music; **7A** written for the game; **8A** recorded hits, made-in-code clicks.
- **Music changed to 8-bit** (2026-12-29; asked for in the 08b playtest): it replaces 6C. The three lo-fi test tunes
  had been liked, but the music of the game is 8-bit, made like the frog project's songs.
- **2A** the "Next" line becomes his quest, **but not in the middle of the screen** and not as one more thing to look
  at: "I like the approach of that, but I don't like that it's also in the middle of the screen." Where it sits is
  picked in pictures first (§5).
- **5B Junkpaw Mountain**, for now: "okay, but we have to look into it more." Looked into on 2026-12-24, below.

- **Quest place A**, under the diamonds, and **button style 3** with a green main button: "Lets go for Style 3 but
  with the CTA Green like in style one" (2026-12-24).

- **Name: keep Junkpaw Mountain** (2026-12-24), knowing about Junk Mountain (below).

**Name check (2026-12-24).** No game or trademark called "Junkpaw" turned up (Steam, itch.io, Google Play, web search,
the EU's TMview trademark search). **But [Junk Mountain](https://store.steampowered.com/app/5567570) came out on Steam
on 2026-12-10**: an incremental game about a junkyard with sorting belts. It is one syllable away from our name and the
same kind of game, so players could mix the two up or think ours copies it.

| | Name | Found |
|---|---|---|
| **A** | **Mount Leftover** | No game by that name on Steam, itch.io or in web searches; no TMview trademark. |
| **B** | **Raccoon Removal Co.** | No game by that name on Steam or in web searches; no TMview trademark for "raccoon removal". |
| **C** (picked) | **Junkpaw Mountain** | Free as a name, but close to Junk Mountain. |
| **D** | A name of your own | Gets the same check. |

This is a search, not legal advice; Apple's app store and national trademark offices were not searched one by one.
The name on the title screen stays a one-line change.

## 15. What stays

Everything from specs 04-08b: the world, the crew, machines, the tree, the flow bar and hints, the Work page, the
pixel look, the one money and saving.

## 16. Playtest questions

1. (For a first-time player) Did you know what to do in the first 5 minutes without asking?
2. Did the tour get in the way, or was it too short?
3. Did the quests give you something to aim for? Did "Show me" find the right place?
4. Did you ever miss something the Foreman said? Did you open the book?
5. Does the title screen feel like the start of a real game?
6. Is the music something you would leave on for an hour? Did any sound get annoying?
