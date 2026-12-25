# 08c — Full belts

Status: **draft**. Approved once the product owner merges the pull request. Choice 1 (§3): **A** (product owner, 2026-12-25).
Milestone: **M3**, still before the machine age. Comes before the rest of spec 09.
Based on the [spec 08b playtest](../research/04-spec-08b-playtest.md) and its "Causes found" section.

## 1. Goal

**Are the belts full, and is there always something worth buying soon?**

You stopped at about 7 % removed: too bottlenecked. A replay of your save shows why:

| What the replay shows | Number |
|---|---|
| What the home belts can carry, and what the crew brings them | about 1,000 a second, and 120 |
| Haulers standing at a pile, loading | about 20 of 25 |
| Smashers carrying instead of smashing | 11 of 20 |
| Of the 10 cheapest things on sale, how many really raise the income | 3 |
| 18 more smashers (they cost millions) | 5 % more income |

## 2. What the player experiences

1. Junk goes home in a **steady stream**. The belts are full, early and late, and they get visibly wider as your
   crew grows.
2. There are **two jobs** to keep an eye on: smashing and carrying. Piles grow: hire haulers. Piles are gone: hire
   smashers. You see which from the mountain, and one to a few cheap hires fix it.
3. **Something worth buying comes every minute or so**, and more often the further you are.
4. What you buy, you feel: more junk rolls home, or each thing pays more.
5. Nothing on screen tells you that you are doing it wrong.

## 3. Choice (decided)

**Decided (product owner, 2026-12-25): A.** B stays here for the record.

**Choice 1: you buy a smashing upgrade while carrying is short (or the other way round). What happens?**

With two jobs, a better mallet cannot bring more junk home while the haulers are the ones who are short.

| | What it means | How it feels |
|---|---|---|
| **A** ⭐ Every upgrade also makes junk pay a bit more | A better tool, bear or basket does its own job **and** raises what each thing pays. The card says both. | No purchase is ever wasted. |
| **B** It waits | The upgrade only does its own job. The card says "Helps once you have more haulers." | A clearer puzzle, but some purchases do nothing for a while. |

## 4. A steady stream

- **Loading takes a few seconds**, however big the load (today: about a minute).
- Loads are sized so that haulers make **many trips**. Early on, with the long walk home, a hauler brings about as
  much as today.
- Smashers and bears **smash**. They help carry only when the pile at their face is full (today: from half full).

## 5. Belts that fit the crew

- A belt **looks full**: how wide and how fast it runs follows what the crew brings, not far above it.
- A belt, lift or pipe gets bigger only when junk has really piled up for a while, never because of one delivery.
- They still never hold the crew back for more than a short moment (kept from spec 08b).
- Upgrades of the belt home, lift and pipe must do something you can see and earn from (§7), or they leave the
  Machines menu and the builders do that work alone.

## 6. Hiring

- **One at a time again.** Groups of 9 go. (An optional "buy 5" comes later.)
- **Smashers cost at most about three times as much as haulers** (today: 16 times for one).
- Prices rise gently from hire to hire, and no era makes them jump (today the factory makes them 13 times dearer).
- One hire never costs more than about a minute of income.
- The Hire menu says calmly which job is short: "Piles are growing" or "Room for more smashers".
- "Send one away" stays.

## 7. Pace and purchases

- **Every upgrade raises the income by at least 2 %** or opens something new (a depth, room, a machine). Upgrades
  for your fist count what the fist brings home. This replaces the 2026-12-22 rule that a purchase may be judged by
  its own job alone.
- A hire raises the income whenever it is for the job that is short.
- **The next purchase that raises the income is never more than 2 minutes away**; after the first half hour it is
  usually about 1 minute, and the last hour has more purchases than the first.
- Upgrades that cannot meet this get a new effect or are removed.
- Prices rise gently. A few big ones (eras, the lift, the factory) may take longer to save for, with other things
  to buy in between.
- **The game stays about 3 hours.** Prices, loads and what things pay are retuned together.

## 8. Screen

- **The red line is gone** ("... is the limit ... Next: ...").
- The Dig > Carry > Lift > Belt > Press bar moves into the Crew menu, on the Work tab, without red.
- **Bears no longer stand on top of each other.**

## 9. Saving

- A spec 08b save loads with the crew, the tree, the machines and the money kept. Belts, lifts and the pipe are
  sized anew for the crew. Prices are the new ones.
- Save, reload and compare tests as always.

## 10. How it is checked

The balance model missed this, so **a bot plays the real game** and measures it, from the start to the end.

- [ ] Once the belts have a motor, the home belts are at least 70 % full on average
- [ ] No belt, lift or pipe grows because of a single delivery, and none holds junk back for more than a minute
- [ ] At most 1 smasher in 10 is carrying while the pile at its face is not full
- [ ] Every upgrade on sale raises the income by at least 2 % (fist upgrades: with the fist) or opens something new
- [ ] A shortage is fixed by at most 5 hires that cost at most 2 minutes of income together
- [ ] The next purchase that raises the income is never more than 2 minutes away
- [ ] The mountain is empty after 2.8 to 3.5 hours
- [ ] Hiring is one at a time; a smasher costs at most about three haulers
- [ ] The red line is gone, the bar is on the Work tab, bears do not overlap
- [ ] 60 fps on the product owner's PC, as before
- [ ] A spec 08b save loads and plays on; save, reload and compare test

## 11. Build order

The product owner playtests once, at the end.

1. The bot and its new measurements (they fail today).
2. Steady stream: loading, loads, smashers smash.
3. Belts that fit the crew.
4. Hiring one at a time, new prices for hires.
5. Every upgrade pays (choice 1); prices and length retuned.
6. The red line, the bar, the bears.
7. Speed check and old saves.

## 12. Not in this spec

- A much bigger tree with a few expensive keystones (your idea): after this works.
- Menus, the X button, Home, statues and relics, the "Next" line covering menus: next.
- The fist (helping at the start, grabbing), the mountain's edge, the walkway, the title screen, music (8-bit).

## 13. Playtest questions

1. Were the belts full?
2. Was there always something you wanted to buy soon?
3. When piles grew or vanished, did you see it and could you fix it quickly?
4. Did every purchase feel worth it?
5. Did it speed up as you went?
