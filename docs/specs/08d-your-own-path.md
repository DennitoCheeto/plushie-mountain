# 08d — Your own path

Status: **choices made** (product owner, 2026-12-29: 1A, 2A, 3A). Approved once the product owner merges the pull request.
Milestone: **M3**, still before the machine age.
Based on the [spec 08c playtest](../research/05-spec-08c-playtest.md), points 1-9.

## 1. Goal

**Can I always buy something in the direction I want, and do I feel it?**

## 2. What the player experiences

1. **You choose your path.** Every upgrade has its own price, and only buying it makes it dearer. You take the cheap
   one now, or save for the dear one you like more.
2. **No area goes dead.** Fist, Crew, Smashing, Hauling and Base always have something within reach. Whether you are
   short of scrap or of haulers, there is something to do about it.
3. **A belt upgrade is something you see**, and the belt never suddenly races.
4. Your income climbs. As you go you may get a bit overpowered, and that is fine.

## 3. Choices for the product owner

**Decided (product owner, 2026-12-29): 1A, 2A and 3A.** The other options stay for the record. ⭐ is what Claude recommended.

**Choice 1: what does a faster belt look like?**

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ Every level is seen | Each belt level raises the speed the belt always runs at | You buy "faster" and it is faster. With little junk the belt looks thinner. |
| **B** Full look first | Speed follows the junk, as today; the card only says what you really get | Fuller belts, but speed upgrades stay quiet |

**Choice 2: the burst of speed after a purchase**

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ Gone | A belt only changes speed gently | Calm; no spikes and gaps in the income |
| **B** A small one | Half as fast again for a moment, eased in and out | A little cheer remains |

**Choice 3: bonks**

| | What it means |
|---|---|
| **A** ⭐ Half as often from the start | Helmets and "Bounce back" still help, and are cheap enough to reach |
| **B** A third as often | Bonks become a rare joke |

## 4. Prices

- Each upgrade has **its own ladder**: the next level costs about **3 times** the last one (2 to 5). No price is tied
  to a planned minute.
- **No markup for a later era**: an old upgrade stays at its price.
- **What you can see, you can soon afford:** when an upgrade opens, its first level costs at most about **10 minutes**
  of income. A few big goals (eras, the lift, the factory) may take longer and are marked as such.
- **Every area** has a purchase within about 10 minutes' income, as long as it has something left.
- Smashing and hauling upgrades come at a similar pace.
- Every upgrade still raises the income or opens something new (spec 08c §7).

## 5. Hiring

- A smasher costs at most **3 times a hauler at the same count** (your 15th smasher against your 15th hauler).
- A shortage is fixed by at most 5 hires that cost at most 2 minutes of income together (spec 08c, not met then).

## 6. Belts

- **First we find out why yours are empty:** your save is replayed and measured before anything is changed.
- Belts, choice 1 and choice 2.
- The income shown never drops because you bought something.

## 7. Helping at the start

Before there is a belt, your fist can grab junk from a pile and throw it home from where the piles lie.

## 8. Length

About 3 hours stays the aim, but **fun comes first**. If cheaper prices make it shorter, we add content instead of
raising prices. This replaces spec 08c's "2.8 to 3.5 hours" as a hard limit; the model reports the length.

## 9. Saving

A spec 08c save loads with crew, tree, machines and money kept; prices are the new ones. Save, reload and compare.

## 10. How it is checked

The bot plays in **several styles** (crew first, fist first, mixed), some using the fist and buying late.

- [ ] In every style, each area with something left offers a purchase within 10 minutes of income
- [ ] A first level costs at most 10 minutes of income when it opens (marked big goals aside)
- [ ] The next level costs 2 to 5 times the last; no price changes with the era
- [ ] A smasher costs at most 3 haulers at the same count; a shortage is fixed as in §5
- [ ] The replay of the PO's save shows filled belts; the cause of the empty ones is written down
- [ ] Choices 1-3 are built
- [ ] Before the first belt the fist brings junk home
- [ ] 60 fps on the PO's PC; a spec 08c save loads; save, reload and compare test

## 11. Build order

Small steps; **the PO plays after step 3** and again at the end.

1. Replay the save: why the belts are empty; fix it.
2. Belt speed and burst (choices 1, 2), bonks (choice 3).
3. Prices: own ladders, no era markup, smashers against haulers.
4. The bot's styles and tuning.
5. Helping at the start, old saves, speed check.

## 12. Not in this spec

Menus, look and music (second lane), a much bigger tree with keystones, spec 09's guided start, the village.

## 13. Playtest questions

1. Could you always buy something in the direction you wanted?
2. Did you choose your own path?
3. Did you feel every belt upgrade? Were the belts ever empty?
