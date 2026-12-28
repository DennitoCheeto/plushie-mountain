# Tooling

- `tools/test.sh` runs GUT headless (`--shard=unit` or `--shard=scenarios`). `tools/check.sh` type-checks all
  scripts. Both run in Git Bash.
- CI runs the scenario tests in four jobs (`tools/test.sh --shard=scenarios:1/4`). The files are split by the
  seconds in `tests/scenario_times.txt`, so the jobs take about equally long; a new file counts as 10 s. When
  one job gets much slower than the others, refresh the list from the CI log times.
- Godot sometimes hangs at exit on Linux CI after all tests ran; `tools/test.sh` then judges the run by the
  JUnit report.
- Lint and format (`gdlint`, `gdformat`, gdtoolkit 4.5.0) run in CI. They need Python, which is not installed
  on the product owner's PC.
- No Python on the dev PC: lint/format run from a portable Python in a temporary folder (python.org 3.12
  embeddable zip, `import site` enabled, `pip install gdtoolkit==4.5.0`).
  Smart App Control blocks the `gdformat.exe` / `gdlint.exe` launchers: run `python.exe -m gdtoolkit.formatter
  src tests` and `python.exe -m gdtoolkit.linter src tests` instead. Smart App Control also blocks the
  newest `regex` wheel (a DLL gdtoolkit needs): `pip install "regex==2024.11.6"` loads.
- Long Bash heredocs containing apostrophes can fail to parse: write files with the Write tool.
- In scenario tests, call `main._unhandled_input(event)`: clicks pushed into the viewport can be swallowed by
  the GUT runner's own window.
- Screenshots and speed: a scratch `extends SceneTree` script (typed code only) that instantiates
  `main.tscn`, run with `-s <script>` through `tools/hidden.ps1` (next line), saving `root.get_texture().get_image()`.
- **Anything that needs a window runs through `tools/hidden.ps1`**, never with Godot directly. A 1920x1080
  window fills the product owner's main screen and takes the keyboard. The script opens it on a separate
  Windows desktop that nobody sees; the game draws as usual there, without sound. Same options as Godot, from
  Git Bash: `powershell -NoProfile -ExecutionPolicy Bypass -File tools/hidden.ps1 --path . -s <script> -- ...`.
  Output and exit code come through, and stopping the script stops the game. Only a playtest opens a
  visible window.
- Scenario tests about your own hands stand the gremlin still (`smasher.process_mode`), or it takes things too.
- `tools/play.gd` plays the real game headless, much faster than real time, and compares it with the balance
- Spec 08c targets: the model's are in `data/balance_targets.tres` (`earns`, `next_earning`, `shortage`, `hire_price`,
  `speeds_up`; switched on by the ticket that meets them); the running game's (belt fill, junk held, carrying
  smashers) are measured by `PlayMeter` (src/shop) and printed by the bot every minute.
  model: [pit.md](pit.md) "Why people are faster".
- For a speed check, also turn vsync off and record the worst frame, not only the average.
- **Merging:** a squash merge on GitHub makes the account's main email the author, and `--author-email` refuses
  the noreply address. The repo is public, so merge ticket PRs with `gh pr merge <nr> --rebase --delete-branch`:
  that keeps each commit's own (noreply) author. Keep ticket branches to one commit (amend before pushing).
- **GUT's output panel covers the right of the screen** (x > ~1290) and catches mouse events pushed into
  the viewport there. Tests that click controls on the right hide `GutRunner/GutLayer` first
  (`test_12_menus`); `get_viewport().gui_get_hovered_control()` tells what is under the mouse.
- GUT's `wait_seconds` / `wait_until` count game time (they speed up with `Engine.time_scale`). To measure
  game time yourself, add up `get_process_delta_time()` on `get_tree().process_frame`.
- A GDScript lambda copies a plain local number when it is made; keep a changing count in an array.
- gdformat on Windows writes CRLF line endings into the files it reformats; turn them back with `sed -i 's/\r$//' <files>` before editing them again.
- **Timing in scenario tests:** the first frames after setup can be long (the runner catches up physics
  ticks), so a thing falling one cell can pass a head in one step, and a working hauler can start a new
  pressing in the middle of a test about the press. Stand the crew still and slow what must be seen (a
  copy of the rules, e.g. `gravity`) instead of hoping for short frames (#77: `test_05`, `test_25`).
- `tools/check.sh` can mark a script ✗ with no error under it (`test_39_flow_bar`): Godot crashes while
  quitting (exit code 139), on `main` too. The script is fine; CI does not show it.
- To run one test script: `tools/test.sh --shard=scenarios -gselect=test_11_saving`. GUT's `-gtest` does **not**
  narrow the run: `.gutconfig.json` still adds both test folders, and the whole suite takes over 20 minutes.
