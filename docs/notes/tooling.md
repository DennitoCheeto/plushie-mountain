# Tooling

- `tools/test.sh` runs GUT headless (`--shard=unit` or `--shard=scenarios`). `tools/check.sh` type-checks all
  scripts. Both run in Git Bash.
- Godot sometimes hangs at exit on Linux CI after all tests ran; `tools/test.sh` then judges the run by the
  JUnit report.
- Lint and format (`gdlint`, `gdformat`, gdtoolkit 4.5.0) run in CI. They need Python, which is not installed
  on the product owner's PC.
- No Python on the dev PC: lint/format run from a portable Python in a temporary folder (python.org 3.12
  embeddable zip, `import site` enabled, `pip install gdtoolkit==4.5.0`).
  Smart App Control blocks the `gdformat.exe` / `gdlint.exe` launchers: run `python.exe -m gdtoolkit.formatter
  src tests` and `python.exe -m gdtoolkit.linter src tests` instead.
- Long Bash heredocs containing apostrophes can fail to parse: write files with the Write tool.
- In scenario tests, call `main._unhandled_input(event)`: clicks pushed into the viewport can be swallowed by
  the GUT runner's own window.
- Screenshots and speed: a scratch `extends SceneTree` script (typed code only) that instantiates
  `main.tscn`, run with `-s <script>` without `--headless`, saving `root.get_texture().get_image()`.
- Scenario tests about your own hands stand the gremlin still (`smasher.process_mode`), or it takes things too.
- For a speed check, also turn vsync off and record the worst frame, not only the average.
- **Merging:** GitHub's squash merge signs the commit with the account's main email unless told otherwise.
  Always merge with `gh pr merge <nr> --squash --delete-branch --author-email
  216903375+DennitoCheeto@users.noreply.github.com` (the repo is public).
