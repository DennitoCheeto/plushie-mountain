# How the factory works

The same assembly line as Stuffed.

```
Vision ──> Spec ──> Issues ──> Branch + Code + Tests ──> Pull Request ──> CI checks ──> Merge ──> Milestone acceptance
 (you)     (both)   (Claude)        (Claude)              (Claude)         (automatic)  (Claude)        (you)
```

| # | Station | Who | Output |
|---|---------|-----|--------|
| 1 | Vision | Product owner | `docs/specs/00-product-vision.md` |
| 2 | Feature spec | Claude drafts, product owner approves | `docs/specs/NN-name.md` with acceptance criteria |
| 3 | Issues | Claude | Small GitHub issues, each doable in one PR |
| 4 | Implementation | Claude | Branch per issue, code + tests |
| 5 | Quality gate | GitHub Actions | Lint, format, type check, unit and scenario tests, Windows build |
| 6 | Merge | Claude | Lands on `main` once **CI passed** is green |
| 7 | Milestone acceptance | Product owner | Play the build, accept or request changes |

**Milestone acceptance is a playtest, not a checklist.** Tests prove that things work; only playing shows
whether it is fun. Claude says what is new and asks a few feel questions.

**Only milestones are playtested** (product owner, 2026-12-01): no playtest after single tickets or build
steps; Claude goes straight on to the next issue. The playtest comes when a whole spec is built.

## Playing a build

- **One pull request:** open it on GitHub, find the bot comment "🎮 Windows build", download, unzip, run
  `LostAndFound.exe`.
- **Latest `main`:** GitHub repo → **Releases** → **latest** → `LostAndFound-windows.zip`.
- If Windows says "Windows protected your PC" (the exe isn't signed): **More info → Run anyway**.
