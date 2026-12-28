# CLAUDE.md — Rules of the Lost & Found Mountain software factory

Lost & Found Mountain (working title) is an active 2D incremental game for PC: hire and equip an army of junkyard
raccoons (pixel art) and remove a massive mountain of lost things. The product source of truth is
[docs/specs/00-product-vision.md](docs/specs/00-product-vision.md). The workflow is in
[docs/process.md](docs/process.md).
**Current status and next step** (one page at most; update it in the same PR as the work):
@docs/status.md
**Technical notes** (solved traps, how each system works): [docs/notes/README.md](docs/notes/README.md).

## Roles

- **Product owner (human):** decides *what* gets built. Approves **specs** and does the **milestone acceptance**
  by playing the game on their PC. A PC gamer, not an experienced developer: explain decisions in plain language.
- **Claude (factory):** turns approved specs into issues, code, tests and PRs, and **merges ticket PRs itself
  once CI is green**.

### Merge rules

| PR type | Who merges |
|---------|------------|
| Spec PRs (`docs/specs/…`) and anything that changes a product decision | Product owner only |
| Implementation / chore PRs for an approved spec | Claude, as soon as CI is green |

Never merge on red or pending CI (`main` is protected: it needs the green **CI passed** check). Tell the product
owner in the chat what was merged.

## Communication

- Talk to the product owner in **English**.
- End **every** reply with a clearly marked section **"👉 Your task now"**: concrete numbered steps (exact clicks,
  expected result, what to report back). If nothing is needed, say so.
- Code, comments, commit messages, issues, PRs and docs in the repo are in **English**.
- **Keep chats short.** After a finished step (a merged ticket or two, an approved spec, a milestone playtest), update
  `docs/status.md` and the notes, then tell the product owner to start a new chat and give them the one line
  to paste.

## This repository is public

No real names, email addresses, private photos or other personal details in files, commits, issues or PRs.
Commit with the GitHub `noreply` address (set in the repo's local git config).

## Tech stack

- **Godot 4.7.2** (standard build), **GDScript with static typing everywhere** (untyped declarations are errors).
- Tests: **GUT 9.7.1** (`addons/gut/`), run headless.
- **Never open the game's window on the product owner's screen** while testing: it covers what they are doing.
  Tests run `--headless`; clips, screenshots and speed checks run through `tools/hidden.ps1`
  ([tooling.md](docs/notes/tooling.md)).
- Target: Windows desktop. The exe is built in CI from Linux.
- Local Godot: `%USERPROFILE%\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe`.
- No purchased assets. Art is drawn in code; sounds are generated or CC0 (list them in `docs/art/credits.md`).

## Project layout

```
src/            game code and scenes (one folder per feature)
data/           balance numbers as .tres resources
tests/unit/     unit tests for pure logic (test_*.gd)
tests/scenarios/ scenario tests: real scenes, simulated input and time (test_NN_*.gd)
addons/gut/     vendored test framework, never edit
docs/           specs, status, technical notes, research (ignored by Godot via .gdignore)
tools/          helper scripts
```

## Hard rules

1. **Spec first.** No feature code without an approved spec in `docs/specs/` and a GitHub issue.
2. **Never commit directly to `main`.** One branch per issue: `feat/<issue-nr>-short-name`, `fix/...`, `chore/...`.
3. **Small PRs.** One issue = one PR (`Closes #12`).
4. **Tests are part of done.** Pure logic needs unit tests; every player-visible acceptance criterion gets a
   scenario test. Prove new tests can fail.
5. **CI must be green** (lint, format, type check, tests, Windows export).
   On the PC run only the unit tests and the scenario tests the change touches
   (`tools/test.sh --shard=scenarios -gselect=…`); the full run is CI's job.
6. **Product test.** After a session the player should be able to say: *"We took a real bite out of that
   mountain, my crew is much stronger, and I want to see the next thing I can give them."* Features that serve none of
   this wait.
7. **Respect "Not in the first version"** (vision §10).
8. **Balance lives in data**, not in code.
9. **Never lose progress.** Anything that saves is covered by a save, reload and compare test.
