# Saving

- `SaveFile` writes one binary file (`user://save.dat`, Godot's `store_var`) behind a short text mark and a
  `version`. It is written to `save.dat.new` first and then renamed, so a crash while writing keeps the old
  save. A missing file, another file, a broken one or another version all mean a fresh start (with a warning).
- `Main.save_data()` gathers everything (`GameSave.data_of`, src/main/game_save.gd; loading what lay
  around and what was carried is `GameSave.load_loose`); each part has its own `to_save()` / `load_save()`:
  `MountainGrid` (per column how many first things are untouched + the ids above them, removed count, columns still sliding),
  `Stock`, `Upgrades` (levels **by name** and the skill tree by node id, so new items and nodes keep old saves working; clamped on load; saves from before the tree are converted),
  `Debris` (loose thing ids and spots; things in the air are saved where they will land), the gremlins'
  x positions (and each smasher's spread), what each hauler carries, and the view.
- Loose drawings carry `Mountain.THING` (their id) and `Debris.KIND`; `Mountain.drawing_of(id)` draws one again.
- The grid is loaded **before** the mountain enters the tree: the drawings and the far picture are then
  built from it as usual. Hires are made from the upgrade levels; saved spots are used where present.
- When: every `Main.AUTOSAVE_SECONDS` (30), on the window's close request, and on Esc. A full save of the
  2-million-thing world takes about 0.5 ms (15 KB after 3,000 digs; #88), so autosaving does not stutter.
- **Only the real game uses the player's file:** `Main.save_path` is set in `_enter_tree` only when Main is the
  tree's `current_scene` (true for the started game and after `reload_current_scene`, false under GUT).
  Tests set their own path; `test_11_saving` compares `save_data()` before closing and after starting.
- "Start over" (`SettingsCorner`, bottom right) asks first; yes erases the file, clears `save_path` (so the
  old game is never saved again) and reloads the scene.
- Statues: `Upgrades.to_save()["statues"]`; the finds out in the world: the grid (`find_ids`) and
  `save_data()["finds"]` (how many turned up, seconds to the next) ([finds.md](finds.md)).
- **Adding something that must be saved** (tree, base, vehicles): give it `to_save()` /
  `load_save()`, add it to `GameSave.data_of` and the loading in `Main._ready` (or `GameSave.load_loose`), tolerate a missing key
  (old saves), and extend `test_11_saving`. Raise `SaveFile.VERSION` only when old saves cannot be read.
