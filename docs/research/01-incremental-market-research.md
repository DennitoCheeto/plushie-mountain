# Incremental games: market research

Research date: 2026-11-29
Purpose: input for `docs/specs/00-product-vision.md` (factory station 1).

## Summary

1. **The genre is hot and crowded at the same time.** A few small games sell hundreds of thousands of copies; the typical one earns very little.
2. **What sells:** a hook you understand in seconds, progress you can *see* on screen, and a strong personality.
3. **What fails:** copies of the same "click the nodes, buy the skill tree" template, upgrades that change nothing, and players expecting something else than they get.
4. **Short games with an ending are accepted and often praised**, as long as the store page and trailer make the length clear.

## The hits

| Game | What you do | Reported success |
|---|---|---|
| Shelldiver ($4.99) | Cozy diving/mining with a skill tree | ~98-99% positive, up to ~17k reviews |
| A Game About Digging A Hole ($4.99, 3D) | Dig in your garden, upgrade your shovel | ~1.2-1.3M sold (tracker estimates) |
| Rusty's Retirement | Farm that idles at the edge of your screen | 880K+ copies |
| Scritchy Scratchy | Scratch lottery tickets, then automate it | 650K+ copies, $3M+ |
| The Farmer Was Replaced | Write code that automates a farm | 640K-960K copies (the source contradicts itself) |
| Tower Wizard | Build up a wizard tower | ~555K copies |
| Cast n Chill | Calm fishing | 550K+ copies |

Figures are from third-party reports and estimates, not from Steam. Playtime, base price and review scores
were not available for most of them.

## The other side

- One developer newsletter cites about 1,000 incremental releases in 2026.
- Median revenue estimates for incremental games range from about $300 to $1,500, depending on the source.
- A GameDev News article (about half a year old) says "node buster" games share one structure and look, and that
  players filter them out faster.

## What players love

- **A visible, physical change that you cause** (a hole gets deeper, a place transforms).
- **A satisfying skill tree** (Shelldiver's most repeated praise).
- **Clear goals** and steady progress without demanding constant attention (Tower Wizard).
- **Cozy, polished presentation** and personality: story, characters, music (Shelldiver, It's Fine).
- **Short and finished** rather than dragged out (Shelldiver; some also call it too short).
- **Automation** that takes over the work you have mastered.

## What players hate

- Forced resets ("prestige") on a timer, or resets that only give a small number boost.
- Weak upgrades that feel like nothing; boring tree design; awkward tree navigation.
- Heavy clicking with no automation (some players are fine with clicking).
- Theme as a coat of paint that has nothing to do with the mechanics.
- Mismatched expectations: MMO98 sold well at launch, then dropped to "Mixed" (59%), partly because players
  expected a deeper or longer game.
- An unbalanced late game: some players push the systems much harder than planned.
- "Idle" in the tags but no progress while the game is closed.

**Evidence quality:** the complaints come mostly from itch.io comments, one Reddit thread and review
summaries, not from a systematic reading of Steam reviews. Treat them as directional.

## Graphics

- Successful games range from simple 2D pixel art to plain 3D. No source compares 2D and 3D directly.
- **Judgement (not from sources):** for us, 2D drawn in code is the better choice. We buy no art, the approach
  is proven in Stuffed, and automated tests are easier. 3D has a higher risk of looking cheap.

## What this means for our vision (proposal, not decided)

1. One satisfying action, which later automates itself.
2. The whole screen visibly transforms from start to end.
3. Every upgrade changes something you can see or hear, not only a percentage.
4. 3-6 hours with a real ending; say so up front.
5. A topic where the mechanics *are* the theme.

## Not yet checked

- Direct competitors for whichever topic we pick.
- Steam review texts of the closest competitors (what exactly people praise and hate).

## Sources

- https://appmagic.rocks/research/idle-steam-games-2026
- https://gamedevreport.beehiiv.com/p/lessons-from-a-hit-incremental-game-and-john-carmack-s-advice
- https://en.gamespark.jp/article/2026/11/28/2777.html
- https://indieforgames.com/best-incremental-games-steam/
- https://vaporlens.app/app/3862670/shelldiver
- https://vaporlens.app/app/3372980/tower_wizard
- https://steam-revenue-calculator.com/tags/incremental
- https://www.steampageanalyzer.com/blog/median-steam-game-2026
- https://app.sensortower.com/vgi/game/a-game-about-digging-a-hole
- https://gamalytic.com/game/3244220
- https://gamedev.net/news/3928/
- https://gamedevreport.beehiiv.com/p/how-saturated-is-x-genre-don-t-let-ai-atrophy-your-skills
