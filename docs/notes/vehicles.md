# Vehicles: trucks and diggers (#52)

- **Bought in the Vehicles menu** once the factory stands (era 3). `Upgrades.Item.TRUCK` and `DIGGER`
  count how many there are (up to `truck_most`, `digger_most`, each one dearer by `*_growth`);
  `TRUCK_LEVEL` and `DIGGER_LEVEL` are levels for all of them at once (the card's second button). A
  digger needs a truck, levels need one of their vehicle (`Upgrades.is_open`). Vehicles take no room
  at the base. Prices, level names and what each level gives (`truck_beds`, `truck_speeds`,
  `digger_buckets`, read with `ShopRules.truck_bed(level)` and so on) are in `data/shop_rules.tres`;
  how they work (loading pace, reach, convoy gap, scoop time) in `data/crew_rules.tres`.
- **`Truck`** (src/vehicles) is not a gremlin: never bonked, never cheers. States: OUT (drive to the
  thing that has lain longest and load: the driver throws one thing in every `truck_load_seconds`
  from within `truck_reach` of the middle of the bed), HOME (bed full, or nothing loaded for
  `truck_patience_seconds`: honk, drive home), TIP (turned round, the back of the bed over the press,
  the bed tips, `delivered(kinds)` goes to `Main._on_delivered` like a hauler's load).
- **Convoy:** every truck holds the shared `Main.trucks` array. Driving the way of its lane (1 out,
  -1 home), a truck stops `convoy_gap` behind the one ahead on the same lane, so trucks queue at the
  pile and at the press and never pass each other; driving home they use a lower lane and pass the
  ones going out. Trucks bought together wait at the factory door until the one before is a gap
  ahead. Reversing (a truck moving back to an older thing) ignores the convoy.
- **`Digger`:** goes to where the oldest thing lies (its bucket over it, never into the mountain; each
  digger `APART` further back) and serves its own truck: `chosen_truck()` shares the trucks that
  `wants_load()` out among the diggers, front ones first. That truck parks with its bed under
  `Digger.dump_spot()`. One scoop: down (`debris.take` within `digger_reach`), up over the cab, tip
  into the truck if its bed is within `DUMP_REACH`, else what was scooped falls back to `Debris`.
- **What they carry** stays as hidden drawings inside them (so finds keep being followed, and
  `Finds.arrived` sees them freed when the bed is tipped); the bed shows a heap in `HEAP_STEPS`
  sizes. Saved as `"trucks"`, `"truck_loads"`, `"diggers"`, `"digger_loads"` (x and the thing ids).
  A truck on its way home when the game closes starts again as OUT with its load and goes back home.
- **Drawn** with `Pen` meshes shared by every vehicle with the same look (`Gremlin.shared_mesh`),
  `SIZE` times as big as a gremlin's drawing; positions on the road stay in world pixels, so every
  offset that comes from the drawing (`bed_middle`, `front_x`, the stop at home, `dig_spot`,
  `dump_spot`) is multiplied by `SIZE`. Each level changes the drawing: a bigger bed, a turbo engine
  (stripe, exhaust and flame), a giant bed with a fourth wheel; bigger buckets. Far out (`Gremlin.Look.FAR`)
  a vehicle is a light only.
- **Balance:** `Balance.truck_rate()` adds trucks to the haul rate (there and back, loading a bed by
  the driver and the diggers, tipping). `test_18_vehicles` checks that a real truck drives home about
  as fast as the model says. With trucks and diggers the model buys everything at about 90 minutes.
- Sound: a two-toot horn (`Sounds.HONK`) when a truck sets off; a rattle and dust per scoop.
