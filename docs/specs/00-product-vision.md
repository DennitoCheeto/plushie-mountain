# 00 — Product vision: Lost & Found Mountain (working title)

Status: **APPROVED** by the product owner, 2026-11-29 (with the plushie village).
Based on: [`docs/research/01-incremental-market-research.md`](../research/01-incremental-market-research.md)

## 1. One sentence

A calm, active 2D incremental game for PC where you dig through a gigantic mountain of lost things, find what your
plushie friends are missing, and watch their village grow as the mountain shrinks.

## 2. Who it is for

- The product owner and their partner. Making money is not a goal.
- Someone who wants to sit down, relax and dig for 20-40 minutes.

## 3. Product test

After any session, the player should be able to say:

> "Digging felt good, I found something that made me smile, and I can see how far I've come."

If a feature supports none of these three, it waits.

## 4. The loop

```
A plushie asks for a lost thing  ->  you dig through the pile  ->  "THERE it is!"  ->  you return it
        ^                                                                              |
        +--- new tools, helpers and village <--- thank-you rewards <-------------------+
```

- **Requests:** a plushie shows a picture of what it lost. Several requests are open at once, so there is
  usually something within reach.
- **Digging:** you move things with the mouse. The pile reacts: things slide, tumble and uncover more.
- **Finding:** the found thing gets a big moment and a tiny story ("Böbö's other mitten!").
- **Nothing is wasted:** every other thing you dig out is worth something too (sorted away, recycled, or
  saved for a later request).
- **Rewards:** thank-you gifts buy tools and helpers; returned things bring the village to life.

### The plushie village

The villagers are the plushies known from Stuffed, modelled on real plushies:

| Plushie | Who they are |
|---------|--------------|
| Banane | a banana duck: deadpan and cool |
| Pip | a round polar bear in a scarf |
| Böbö | a big chonky bear |
| BamBam | a long, proper bear with a heart |
| Robbar | a small chubby seal |

More can join later. Personalities and what each one loses are written together with the product owner.

## 5. Getting stronger

Every upgrade changes something you can see or hear. No "+5%" upgrades.

| Kind | Ideas |
|---|---|
| Hands and tools | scoop more at once, brush, leaf blower, magnet, lantern, X-ray glasses |
| Helpers | raccoons that haul junk, mice that sort, a mole that tunnels, a crow that spots shiny things |
| Village | new houses and residents; each one unlocks requests, tools or helpers |

**Helpers do the boring part, never the fun part.** They clear and sort common junk. The "there it is!"
moment stays with you.

## 6. Shape of the whole game

- **3-6 hours, with a real ending.**
- The mountain has layers. Each layer brings new kinds of things, a new tool or helper, and new residents.
- **The big question:** why is there a mountain of lost things, and what is at the very bottom? The answer is
  the ending.
- **You see progress twice:** the mountain gets lower and the village gets bigger and livelier.

## 7. Principles

1. **Digging must feel good before anything else is built.**
2. **Chill:** no timers, no fail state, no enemies.
3. **Never stuck:** if a search takes too long, gentle hints appear (a twinkle, a pointing crow).
4. **Something new regularly:** a new toy, resident or surprise every 10-15 minutes.
5. **No forced resets, no waiting walls, no required fast clicking** (hold the mouse button instead).
6. **Never lose progress:** autosave.
7. **Readable:** a wanted thing must be recognisable when it is partly visible.

## 8. Look, sound and tech (proposal)

- **2D, side view**, so the mountain's height and the village are visible together.
- **Art drawn in code**, nothing bought. Proposal: the soft felt look of Stuffed, so the plushies feel at home
  and their designs can be reused. The style is confirmed on a concept page before it goes into the game.
- **Sound matters as much as art:** every material (wood, metal, cloth, glass) has its own soft sound.
- **Godot 4.7.2, GDScript with static typing**, Windows build. Same tools and factory as Stuffed.
- Main technical risk: many physical objects at once. The first prototype measures this.

## 9. Not in the first version

Steam release, multiplayer, controller support, offline/idle progress, prestige, a second mountain,
translations.

## 10. Milestones

| | Milestone | Question it answers |
|---|---|---|
| M0 | Factory setup: repo, CI, Windows build | - |
| M1 | **Digging toy:** one pile, a few hidden things; try grabbing, scooping, brushing and blowing | Does digging feel good, and which way feels best? |
| M2 | First loop: requests, returning things, first upgrades, first resident | Do we want one more request? |
| M3 | Helpers and village growth | Does progress feel exciting? |
| M4 | All layers, story and ending | Is it 3-6 good hours? |
| M5 | Look, sound and polish | Is it lovely? |

## 11. Decisions so far (product owner, 2026-11-29)

- PC, 2D, played actively, 3-6 hours with an ending, not for money.
- Idea A, "Lost & Found Mountain".
- The village is a plushie village.
- The GitHub repository is public (free automated testing).
- The name is decided later.
- Which digging action is best gets decided by trying them (M1).

## 12. Open questions

1. A name for the game. "Lost & Found" is already used by other games.
2. Art style: felt like Stuffed, or something new (decided on a concept page).

## 13. Closest existing games (quick search, 2026-11-29)

- *Lost and Found Co.*: cozy 2D hidden-object game about returning things; no incremental digging found.
- *Lost & Found*: an adventure-mystery about returning townsfolk's belongings.
- *Trash Digging* (not released): first-person digging through a trash mountain.
- Several 3D needle-in-a-haystack games.

No direct match showed up. This was a few searches, not a complete check.
