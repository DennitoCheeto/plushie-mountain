# Finds and statues (#50)

- **Data:** `data/finds.tres` is a `FindRules`: one `FindInfo` per kind (`id`, `title`, `effect` like a tree
  node's, `values` with one or two entries: a pair has two, the second is the whole value with both home,
  `hints` for the player), the `order` they turn up in (20 finds, 14 kinds, 6 pairs; the second of a pair
  is its id once more), `first_seconds` (240) and `every_seconds` (210), and the columns behind the foot
  where they turn up. Drawings are in code: `FindBook` (src/finds), bright, unlike the muted junk.
  `test_finds` checks the data: a drawing per kind, every statue at least a 10% step, pairs come twice.
- **A find is a thing of the mountain:** `MountainGrid.finds` maps a thing id to its find kind, and
  `ThingLook` draws such an id as the find (brightest tint, `FIND_GROWTH` bigger, top layer). The entry
  stays while it lies around or is carried, so every drawing of it (`drawing_of`, `copy_of`) is a find,
  and its `Debris.KIND` is the find's id. It is saved with the grid (`find_ids`, `find_kinds`).
- **`Finds`** (src/finds, a node in the world) counts down while no find waits in the mountain
  (`left`, divided by the Sharp eyes factor `find_time`), then `place`s the next one on top of a column
  4-11 columns behind the foot (above the smashers' rows). It follows each find (`Out`): in the mountain
  by id (`MountainGrid.locate`, cached cell), once loose by its drawing (`track`, called by
  `Main._on_loose` and when loading). It draws a twinkling pixel star and twinkles there, bigger by
  whole times when zoomed out (`_grow`). No soft light since #77.
- **Click:** `Main` asks `finds.click(point)` before the hands; the reach is 70 world px or 40 screen
  px. A find in the mountain comes out even buried (`MountainGrid.remove(at, true)`); a loose one is
  taken from `Debris.pick`; one on a hauler's head cannot be clicked (it is on its way). The statue and
  its bonus count **at the click** (`sent_home`), the drawing then flies home in an arc
  (`FLY_SECONDS`), tumbling by quarter turns and twice as big from halfway, and the statue shows when
  it lands (`landed`). So a save mid-flight needs nothing
  extra. A clicked find counts as removed (`stock.deliver(1, 0)`).
- **Unclicked:** a hauler carries it like junk; `Main._on_delivered` gives the finds in a load to
  `finds.arrived` (the outs whose drawing is being freed) and they become statues at once. Finds are
  never pressed into diamonds.
- **Statues** (`Statues`, held by `Upgrades.statues`): `add(kind)` returns how many of it are home,
  emits `added` (Upgrades forwards it as `changed`). Factors multiply and bonuses add, like the tree;
  `Upgrades._factor` / `_bonus` combine both for walk, helmet, daze, tool, press, pull, carry, hit things
  and mega. Saved in `Upgrades.to_save()["statues"]` in the order they came home.
- **`Shrine`** (src/finds) is the trophy museum (#75): the museum building at `Camp.SHRINE_X` (2060, past
  the bunks) once the first find is home, then a pedestal per kind from `FIRST`, `APART` 152, with
  candles, flowers and the find's own mountain picture on top (two side by side on a taller pedestal for
  a pair; a new one hops by whole pixels).
  It shows only what `raise` was told (a clicked find shows once it lands).
- **Worship:** builders with nothing to build get a `WORSHIP` life (two in six chances once statues
  stand): walk to a statue, lay a flower (`offered` -> `Shrine.offer`), then bow and dance. When a statue
  lands, every idle builder comes over at once. Haulers and smashers never idle, so they do not worship.
- The balance check does not count statues (they only make it faster). Sharp eyes (You, era 2) is in it.
