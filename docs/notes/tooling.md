# Tooling

- `tools/test.sh` runs GUT headless (`--shard=unit` or `--shard=scenarios`). `tools/check.sh` type-checks all
  scripts. Both run in Git Bash.
- Godot sometimes hangs at exit on Linux CI after all tests ran; `tools/test.sh` then judges the run by the
  JUnit report.
- Lint and format (`gdlint`, `gdformat`, gdtoolkit 4.5.0) run in CI. They need Python, which is not installed
  on the product owner's PC.
- No Python on the dev PC: lint/format run from a portable Python in a temporary folder (python.org 3.12
  embeddable zip, `import site` enabled, `pip install gdtoolkit==4.5.0`).
