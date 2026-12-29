class_name PixelArt
extends RefCounted
## The pixel-art sheets drawn by `tools/art/draw.js` (spec 05) and how they are laid out. One art
## pixel is `ART` world units: at the closest zoom on a 1920x1080 screen that is 4x4 screen pixels.
## Keep the layouts here in step with the drawing tool.

## The raccoon kinds and their animations, in the order of the rows of the raccoon sheet. A smasher
## is drawn once per tool: `SMASHER` plus its tool level.
enum Kind {
	HAULER,
	SMASHER,
	SMASHER_BIG_MALLET,
	SMASHER_PICKAXE,
	SMASHER_DRILL,
	BUILDER,
	DAREDEVIL,
}
## WALK: a stride of 8 pictures (spec 06 §10): each foot comes down in front, moves back along the
## ground two art pixels a picture (`Gremlin.STRIDE`), lifts and swings forwards. WORK: wind up,
## hit, hit (other sparks), rest. IDLE: eyes open, blink. CARRY: walking, paws in front (a load, a
## plank). PUSH: walking behind a cart. DROP: lifting the load, tipping it in. BONK: see
## `BONK_FLYING` and on. CHEER: paws up, higher. SIT: sitting, blinking. WAVE, BOW, DANCE, FLY (arms
## out): two pictures that take turns. TURN: looking at the player, turning round. START: pushing
## off. STOP: braking. CLIMB: on a ladder from behind, hand over hand. SET: putting a load down at
## a belt or a lift stop. RIDE: on a lift, holding the rail (the bear; raccoons have it too).
enum Anim {
	WALK,
	WORK,
	IDLE,
	CARRY,
	PUSH,
	DROP,
	BONK,
	CHEER,
	SIT,
	WAVE,
	BOW,
	DANCE,
	FLY,
	TURN,
	START,
	STOP,
	CLIMB,
	SET,
	RIDE,
}
## In a thing's mesh (`mesh_of`), UV.y says which pixels the low sun can light: none, the top
## edge, or the left edge (every other pixel of each, like a dither).
enum Edge { NONE, TOP, LEFT }

## World units per art pixel.
const ART: float = 4.0
## The 32 colours every sprite is drawn with (Endesga 32).
const PALETTE: PackedStringArray = [
	"be4a2f",
	"d77643",
	"ead4aa",
	"e4a672",
	"b86f50",
	"733e39",
	"3e2731",
	"a22633",
	"e43b44",
	"f77622",
	"feae34",
	"fee761",
	"63c74d",
	"3e8948",
	"265c42",
	"193c3e",
	"124e89",
	"0099db",
	"2ce8f5",
	"ffffff",
	"c0cbdc",
	"8b9bb4",
	"5a6988",
	"3a4466",
	"262b44",
	"181425",
	"ff0044",
	"68386c",
	"b55088",
	"e8b796",
	"f6757a",
	"c28569",
]
const RACCOONS: String = "res://src/art/raccoons.png"
## One cell per frame; the feet stand at `RACCOON_FOOT` in every cell (wide enough for the drill).
const RACCOON_CELL: Vector2i = Vector2i(56, 32)
const RACCOON_FOOT: Vector2i = Vector2i(16, 29)
const RACCOON_COLUMNS: int = 8

## The Foreman (spec 07 §9, `tools/art/foreman.js`): a row per `Mascot.Anim`, the feet at
## `FOREMAN_FOOT` in every cell.
const FOREMAN: String = "res://src/art/foreman.png"
const FOREMAN_CELL: Vector2i = Vector2i(48, 40)
const FOREMAN_FOOT: Vector2i = Vector2i(20, 36)
const FOREMAN_COLUMNS: int = 8
## How many frames each of his animations has: walk, talk, point, wave.
const FOREMAN_FRAMES: PackedInt32Array = [8, 3, 2, 2]
## Each kind has a row per animation, in the order of `Anim`.
## How many frames each animation of a raccoon has.
const FRAMES: PackedInt32Array = [8, 4, 2, 8, 8, 2, 5, 2, 2, 2, 2, 2, 2, 1, 1, 1, 4, 2, 2]
## The bear's and the golem's: a heavy walk of four steps (0: they have no such row).
const BIG_FRAMES: PackedInt32Array = [4, 4, 2, 0, 0, 0, 5, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2]
## The frames of the hit (two, sparks taking turns) and the rest after it, in `Anim.WORK`.
const WORK_WIND_UP: int = 0
const WORK_HIT: int = 1
const WORK_REST: int = 3
## The frames of `Anim.BONK`: flying, landing squashed, seeing stars (two), getting up.
const BONK_FLYING: int = 0
const BONK_LANDED: int = 1
const BONK_STARS: int = 2
const BONK_GETTING_UP: int = 4
## Far away each raccoon is a dot in the colour of its gear (`Kind` order).
const KIND_COLOURS: PackedStringArray = [
	"f77622", "2ce8f5", "2ce8f5", "2ce8f5", "2ce8f5", "b55088", "e43b44"
]

## The bear in purple overalls (the big worker): its animations, one row each. Its WORK is the
## two-handed overhead smash (wind up, slam, slam, rest).
const BEAR: String = "res://src/art/bear.png"
const BEAR_CELL: Vector2i = Vector2i(72, 80)
const BEAR_FOOT: Vector2i = Vector2i(34, 77)
const BEAR_ANIMS: PackedInt32Array = [
	Anim.WALK, Anim.WORK, Anim.IDLE, Anim.BONK, Anim.CHEER, Anim.RIDE
]
## The junk golem. Its WORK is the stomp (one leg up, slam with a small dust ring, the ring
## spreads, standing). A last row holds what is laid over every frame: the chimney smoke
## (`GOLEM_SMOKE_FRAMES` from the left), then the shut eyes (`GOLEM_SHUT_EYES`).
const GOLEM: String = "res://src/art/golem.png"
const GOLEM_CELL: Vector2i = Vector2i(80, 100)
const GOLEM_FOOT: Vector2i = Vector2i(40, 97)
const GOLEM_ANIMS: PackedInt32Array = [Anim.WALK, Anim.WORK, Anim.IDLE, Anim.CHEER]
const GOLEM_SMOKE_FRAMES: int = 4
const GOLEM_SHUT_EYES: int = 4
## Far away the bear is a dot in the purple of its overalls, the golem in its green, twice as
## big as a raccoon's.
const BEAR_COLOUR: String = "b55088"
const GOLEM_COLOUR: String = "63c74d"
const BIG_DOT: float = 2.0

## The vehicles (spec 05 §5), drawn by `tools/art/vehicles.js` in parts that move on their own.
## Each part's sheet is a grid of equal cells; the anchor is the same point in every cell (the feet,
## a hinge, a pivot). Facing the mountain.
## What the haulers push: the wheelbarrow, then a row per cart level, two frames of the wheels
## turning. The anchor is the pushing hauler's feet.
const CART: String = "res://src/art/cart.png"
const CART_CELL: Vector2i = Vector2i(52, 22)
const CART_FOOT: Vector2i = Vector2i(2, 21)
const CART_ROWS: int = 3
## What a golem stamps out of a full pile: a strapped bale of junk, four different ones.
const BUNDLE: String = "res://src/art/bundle.png"
const BUNDLE_CELL: Vector2i = Vector2i(26, 18)
const BUNDLE_FOOT: Vector2i = Vector2i(13, 17)
const BUNDLE_PICTURES: int = 4
## Exhaust puffs: four frames, anchored at the top of the pipe; row 1 for a turbo engine.
const PUFF: String = "res://src/art/puff.png"
const PUFF_CELL: Vector2i = Vector2i(20, 30)
const PUFF_AT: Vector2i = Vector2i(12, 29)
const PUFF_FRAMES: int = 4
## The truck's body: a row per bed size, plain and turbo; columns: two frames of the wheels, then
## the same honking.
const TRUCK: String = "res://src/art/truck.png"
const TRUCK_CELL: Vector2i = Vector2i(124, 44)
const TRUCK_FOOT: Vector2i = Vector2i(70, 43)
const TRUCK_COLUMNS: int = 4
## How long each bed size is, in art pixels.
const TRUCK_BEDS: PackedInt32Array = [40, 50, 62]
## The truck's bed, anchored at its hinge (the back bottom corner): a row per bed size; columns:
## upright with the heap at each step (0 empty, `HEAP_STEPS` full), then tipped up in
## `TIP_PICTURES` steps of `TIP_ANGLE` with the load sliding out, then the same empty.
const TRUCK_BED: String = "res://src/art/truck_bed.png"
const BED_CELL: Vector2i = Vector2i(92, 80)
const BED_HINGE: Vector2i = Vector2i(24, 66)
const HEAP_STEPS: int = 5
const TIP_PICTURES: int = 3
const TIP_ANGLE: float = 0.7
## The digger's body: two frames of the tracks, beacon off, then on.
const DIGGER: String = "res://src/art/digger.png"
const DIGGER_CELL: Vector2i = Vector2i(60, 50)
const DIGGER_FOOT: Vector2i = Vector2i(30, 49)
const DIGGER_COLUMNS: int = 4
## The digger's arm, anchored at its pivot: a picture per angle, `ARM_COLUMNS` to a row, from
## `DIGGER_ANGLES.x` to `.y` in `DIGGER_ANGLE_COUNT` even steps (0 points at the mountain).
const DIGGER_ARM: String = "res://src/art/digger_arm.png"
const ARM_CELL: Vector2i = Vector2i(212, 144)
const ARM_PIVOT: Vector2i = Vector2i(106, 106)
const ARM_COLUMNS: int = 8
const DIGGER_ANGLES: Vector2 = Vector2(-3.05, 0.3)
const DIGGER_ANGLE_COUNT: int = 32
## The digger's bucket, hanging from its pin: a row per size; columns empty, full, tipping out.
const BUCKET: String = "res://src/art/bucket.png"
const BUCKET_CELL: Vector2i = Vector2i(56, 52)
const BUCKET_PIN: Vector2i = Vector2i(28, 24)
const BUCKET_SIZES: int = 3
## The catapult's frame: two frames of the wheels; row 1 with the spring winch.
const CATAPULT: String = "res://src/art/catapult.png"
const CATAPULT_CELL: Vector2i = Vector2i(60, 48)
const CATAPULT_FOOT: Vector2i = Vector2i(30, 47)
## The catapult's arm, anchored at its pivot: a row per arm length (`CATAPULT_ARMS`, art pixels), a
## picture per angle from `CATAPULT_ANGLES.x` to `.y` in `CATAPULT_ANGLE_COUNT` even steps.
const CATAPULT_ARM: String = "res://src/art/catapult_arm.png"
const THROW_CELL: Vector2i = Vector2i(136, 136)
const THROW_PIVOT: Vector2i = Vector2i(68, 68)
const CATAPULT_ARMS: PackedInt32Array = [44, 58]
const CATAPULT_ANGLES: Vector2 = Vector2(2.85, 5.35)
const CATAPULT_ANGLE_COUNT: int = 16

## The base, all built from junk (spec 05 §6), drawn by `tools/art/base.js`. A building's sheet has
## two rows: row 0 its animation while it stands (`frames` pictures, shown `fps` a second), row 1 the
## `BUILD_STEPS` steps the builders put it up in (bare scaffolding, a quarter, half, three
## quarters). Each picture stands on the middle of its cell's bottom row: `building_foot`.
## By kind: [sheet, cell, frames, fps]. A kind that ends in "_low" is that building with another
## level stacked on top (spec 06 §10): a deck instead of its roof, nothing that moves.
const BUILDINGS: Dictionary[StringName, Array] = {
	&"den": ["res://src/art/den.png", Vector2i(56, 60), 4, 6.0],
	&"den_small": ["res://src/art/den_small.png", Vector2i(44, 48), 4, 6.0],
	&"den_small_low": ["res://src/art/den_small_low.png", Vector2i(44, 48), 1, 1.0],
	&"bunks": ["res://src/art/bunks.png", Vector2i(52, 58), 4, 3.0],
	&"bunks_low": ["res://src/art/bunks_low.png", Vector2i(52, 58), 1, 1.0],
	&"garage": ["res://src/art/garage.png", Vector2i(72, 38), 4, 10.0],
	&"sorting": ["res://src/art/sorting.png", Vector2i(48, 24), 4, 8.0],
	&"factory": ["res://src/art/factory.png", Vector2i(64, 84), 4, 6.0],
	&"fridge_tower": ["res://src/art/fridge_tower.png", Vector2i(40, 82), 4, 5.0],
	&"fridge_tower_low": ["res://src/art/fridge_tower_low.png", Vector2i(40, 82), 1, 1.0],
	&"fridge_floor": ["res://src/art/fridge_floor.png", Vector2i(40, 30), 4, 5.0],
	&"fridge_floor_low": ["res://src/art/fridge_floor_low.png", Vector2i(40, 30), 1, 1.0],
	&"water_tower": ["res://src/art/water_tower.png", Vector2i(52, 100), 4, 4.0],
	&"crane": ["res://src/art/crane.png", Vector2i(148, 170), 4, 2.5],
	&"chimney": ["res://src/art/chimney.png", Vector2i(36, 140), 4, 6.0],
	&"boiler": ["res://src/art/boiler.png", Vector2i(44, 66), 4, 8.0],
	&"fair": ["res://src/art/fair.png", Vector2i(72, 54), 8, 5.0],
}
const BUILD_STEPS: int = 4
## The small lift up the side of the fridge tower (spec 06 §10): a pallet on chains (its top row
## `BASE_LIFT_FLOOR` is where raccoons stand, the hook at its top middle) and the beam with the
## pulley that lies on its rails (`POST` tiles).
const BASE_LIFT: String = "res://src/art/baselift.png"
const BASE_LIFT_CELL: Vector2i = Vector2i(24, 26)
const BASE_LIFT_FLOOR: int = 22
const BASE_LIFT_TOP: String = "res://src/art/baselift_top.png"
const BASE_LIFT_TOP_CELL: Vector2i = Vector2i(32, 12)
## The press (row 0: a box with a crank) and the car crusher of each bigger press (rows 1-3), four
## frames of pressing each. `PRESS_WIDTHS` in art pixels; the diamonds come out of the chute at
## `press_chute`.
const PRESS: String = "res://src/art/press.png"
const PRESS_CELL: Vector2i = Vector2i(72, 60)
const PRESS_FOOT: Vector2i = Vector2i(36, 59)
const PRESS_WIDTHS: PackedInt32Array = [24, 44, 52, 60]
const PRESS_FRAMES: int = 4
## The oil-drum fire: four frames of flicker.
const FIRE: String = "res://src/art/fire.png"
const FIRE_CELL: Vector2i = Vector2i(20, 32)
const FIRE_FOOT: Vector2i = Vector2i(10, 31)
const FIRE_FRAMES: int = 4
const WOODPILE: String = "res://src/art/woodpile.png"
const WOODPILE_CELL: Vector2i = Vector2i(32, 20)
const WOODPILE_FOOT: Vector2i = Vector2i(13, 19)
## String lights: a pole with bulbs sagging to the next pole, a row per distance in `LIGHT_SPANS`
## (art pixels), then a pole alone; three frames of blinking.
const LIGHTS: String = "res://src/art/lights.png"
const LIGHTS_CELL: Vector2i = Vector2i(184, 30)
const LIGHTS_FOOT: Vector2i = Vector2i(2, 29)
const LIGHT_SPANS: PackedInt32Array = [176, 88]
const LIGHT_FRAMES: int = 3
## The trophy museum: four frames of the diamond on its roof twinkling.
const MUSEUM: String = "res://src/art/museum.png"
const MUSEUM_CELL: Vector2i = Vector2i(52, 48)
const MUSEUM_FOOT: Vector2i = Vector2i(26, 47)
const MUSEUM_FRAMES: int = 4
## Pedestals: row 0 for one find, row 1 for a pair (two frames of candles flickering each; the find
## stands `PEDESTAL_TOPS` art pixels above the foot); row 2: one to six flowers at the foot.
const PEDESTAL: String = "res://src/art/pedestal.png"
const PEDESTAL_CELL: Vector2i = Vector2i(32, 22)
const PEDESTAL_FOOT: Vector2i = Vector2i(16, 21)
const PEDESTAL_COLUMNS: int = 6
const PEDESTAL_TOPS: PackedInt32Array = [11, 15]
## A diamond popping out of the press: four frames of it spinning, centred.
const DIAMOND: String = "res://src/art/diamond.png"
const DIAMOND_CELL: Vector2i = Vector2i(11, 9)
const DIAMOND_MIDDLE: Vector2i = Vector2i(5, 4)
const DIAMOND_FRAMES: int = 4

const THINGS: String = "res://src/art/things.png"
const THING_CELL: int = 16
## The pictures of the things sheet, one cell each from the left: the junk, then the finds
## ("find_" and the find's id). In the order the drawing tool draws them.
const THING_PICTURES: PackedStringArray = [
	"sock",
	"shoe",
	"teddy",
	"duck",
	"yarn",
	"hat",
	"cushion",
	"ball",
	"tyre",
	"bag",
	"box",
	"crate",
	"book",
	"books",
	"chair",
	"drawer",
	"frame",
	"guitar",
	"barrel",
	"birdhouse",
	"fridge",
	"tv",
	"drum",
	"can",
	"mug",
	"washer",
	"toaster",
	"radio",
	"car",
	"lamp",
	"find_shoe",
	"find_odd_sock",
	"find_duck",
	"find_remote",
	"find_gnome",
	"find_umbrella",
	"find_glove",
	"find_earring",
	"find_toothbrush",
	"find_trophy",
	"find_glasses",
	"find_mug",
	"find_skate",
	"find_die",
]
## Each kind of junk looks like one of two pictures of the same stuff (soft, wood or metal), so
## that the mountain shows about 30 kinds of things while prices and sounds stay as they were.
const JUNK_PICTURES: Dictionary[StringName, Array] = {
	&"sock": ["sock", "shoe"],
	&"mitten": ["teddy", "hat"],
	&"yarn": ["yarn", "bag"],
	&"cushion": ["cushion", "duck"],
	&"ball": ["ball", "tyre"],
	&"block": ["box", "crate"],
	&"book": ["book", "books"],
	&"pencil": ["guitar", "frame"],
	&"button": ["drawer", "birdhouse"],
	&"comb": ["chair", "barrel"],
	&"key": ["can", "radio"],
	&"spoon": ["washer", "lamp"],
	&"bell": ["fridge", "toaster"],
	&"cup": ["mug", "drum"],
	&"car": ["car", "tv"],
}

## The heavy things, each standing on the bottom of its cell.
const HEAVY: String = "res://src/art/heavy.png"
const HEAVY_CELL: int = 24
const HEAVY_PICTURES: PackedStringArray = ["suitcase", "armchair"]

## The grandfather clock, standing on the bottom of its picture.
const CLOCK: String = "res://src/art/clock.png"

## The twinkle over a find: frames of `SPARKLE_FRAME` pixels, side by side.
const SPARKLE: String = "res://src/art/sparkle.png"
const SPARKLE_FRAME: int = 11
const SPARKLE_FRAMES: int = 4

## How a thing deeper in the mountain is darkened: column i is palette colour i, row n is that
## colour n steps darker in its ramp.
const SHADES: String = "res://src/art/shades.png"
const SHADE_STEPS: int = 5

## The dusk junkyard: the sky's bands (their bottom row is the horizon), the stars in front of them
## (their bottom row `STARS_ABOVE` over it), the far heaps with cranes and power lines, the dirt
## ground (its top row is the ground line) and the road. Each repeats to the side; the heaps are so
## wide that no screen shows them twice. The sun is there once, its bottom row `SUN_ABOVE` over
## the horizon; its halo is dithered over the bands, so it lies on a multiple of `SKY_DITHER`.
const SKY: String = "res://src/art/sky.png"
const SKY_DITHER: int = 4
const STARS: String = "res://src/art/stars.png"
const STARS_ABOVE: int = 130
const SUN: String = "res://src/art/sun.png"
const SUN_ABOVE: int = 24
const HEAPS: String = "res://src/art/heaps.png"
## The earth: strips of `GROUND_TALL` rows under each other, each repeating sideways. The first has the
## surface, each next one is darker: for further down.
const GROUND: String = "res://src/art/ground.png"
const GROUND_TALL: int = 80
const GROUND_STRIPS: int = 5
## A strip of `ROAD_TALL` rows per level of the road, under each other: dirt, gravel, paved.
const ROAD: String = "res://src/art/road.png"
const ROAD_TALL: int = 14
const ROAD_LEVELS: int = 3

## The inside of the mountain behind the things: dim junk that repeats both ways.
const PILE: String = "res://src/art/pile.png"

## The screen and the menus (spec 05 §9, tools/art/ui.js). The font: a row of `FONT_CELL` cells, one
## per character of `FONT_CHARS`, each letter white with a dark outline, left aligned; its width is
## read from its pixels. `FONT_ASCENT` rows lie above the baseline.
const FONT: String = "res://src/art/font.png"
const FONT_CHARS: String = (
	" !\"#$%&'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`"
	+ "abcdefghijklmnopqrstuvwxyz{|}~·"
)
const FONT_CELL: Vector2i = Vector2i(7, 11)
const FONT_ASCENT: int = 8
const SPACE_WIDTH: int = 2
## Frames and icons are blown up `UI_SCALE` times in their sheets. A frame is `FRAME` art pixels
## square, its outer `FRAME_MARGIN` stay as drawn and the middle stretches.
const UI_SCALE: int = 3
const UI_FRAMES: String = "res://src/art/frames.png"
const FRAME: int = 12
const FRAME_MARGIN: int = 4
const FRAME_NAMES: PackedStringArray = [
	"panel",
	"window",
	"card",
	"button",
	"button_hover",
	"button_pressed",
	"button_off",
	"go",
	"go_hover",
	"on",
	"danger",
	"danger_hover",
	"badge",
	"plate",
	"plate_hover",
	"plate_pressed",
	"plate_go",
	"plate_go_hover",
]
const ICONS: String = "res://src/art/icons.png"
const ICON: int = 16
const ICON_NAMES: PackedStringArray = [
	"crew", "tree", "vehicles", "diamond", "statue", "settings", "home"
]
## The skill tree's nodes, `NODE` art pixels square, centred, blown up `UI_SCALE` times: a disc
## (bought), a ring (open), a dithered ring (further on), a ring that breathes (two pictures, can be
## bought) and a white ring (under the mouse). White takes the branch's colour.
const NODES: String = "res://src/art/nodes.png"
const NODE: int = 36
const NODE_RADIUS: int = 14
const NODE_BOUGHT: int = 0
const NODE_OPEN: int = 1
const NODE_FAR: int = 2
const NODE_BREATHE: int = 3
const NODE_HOVER: int = 5
## The tree's pictures (spec 06 §8), drawn by `tools/art/tree.js`, blown up `UI_SCALE` times. A
## `TREE_ICON` square icon per name in `TREE_ICON_NAMES`; row 1 holds the same as silhouettes.
const TREE_ICONS: String = "res://src/art/tree_icons.png"
const TREE_ICON: int = 16
const TREE_ICON_NAMES: PackedStringArray = [
	"campfire",
	"den",
	"bunks",
	"fridge",
	"crusher",
	"table",
	"boiler",
	"hammer",
	"mallet",
	"pickaxe",
	"hits",
	"chunks",
	"jackhammer",
	"mega",
	"boot",
	"bulbs",
	"road",
	"basket",
	"grabber",
	"rack",
	"helmet",
	"lamp_helmet",
	"plaster",
	"paw",
	"stomp",
	"speech",
	"poster",
	"wheel",
	"fist",
	"big_fist",
	"quake_fist",
	"hand",
	"ring",
	"rings",
	"lungs",
	"bottle",
	"dumbbell",
	"eye",
	"climb",
	"winch",
	"pallet",
	"fast_belt",
	"long_belt",
	"wide_belt",
	"bundle",
	"pillow",
	"gem",
]
## A big step's picture of what it opens, `MILESTONE` square and cut round; row 1 the silhouettes.
const MILESTONES: String = "res://src/art/milestones.png"
const MILESTONE: int = 50
const MILESTONE_NAMES: PackedStringArray = [
	"bear",
	"golem",
	"drill",
	"level",
	"ladders",
	"lift",
	"belt",
	"level_belts",
	"crank_belt",
	"pipe",
]
## A big step's node, `BIG_NODE` square, centred, the pictures of `NODES` at `BIG_RADIUS`, then
## its gold frame (`BIG_FRAME`, `BIG_FRAME_WIDTH` wide, keeps its colours).
const BIG_NODES: String = "res://src/art/big_nodes.png"
const BIG_NODE: int = 72
const BIG_RADIUS: int = 26
const BIG_FRAME_WIDTH: int = 3
const BIG_FRAME: int = 6

## The quarry in the pit (spec 06 §4, §5), drawn by `tools/art/pit.js`: a ladder rung, a post,
## a piece of a level's walkway and of a strut under it are tiles that repeat (the walkway sideways,
## the others downwards); the headframe over the shaft stands on the middle of its bottom row.
const LADDER: String = "res://src/art/ladder.png"
const LADDER_TILE: Vector2i = Vector2i(8, 10)
## A walkway is a thin metal grid (spec 08b §6).
const GRATE: String = "res://src/art/grate.png"
const GRATE_TILE: Vector2i = Vector2i(8, 5)
const STRUT: String = "res://src/art/strut.png"
const STRUT_TILE: Vector2i = Vector2i(2, 12)
const POST: String = "res://src/art/post.png"
const POST_TILE: Vector2i = Vector2i(4, 10)
const HEADFRAME: String = "res://src/art/headframe.png"
const HEADFRAME_CELL: Vector2i = Vector2i(36, 40)
## The lift (spec 06 §5): its platform (the pallet's top is row `LIFT_FLOOR`, the rope's hook at the
## top middle) and the frame over its well, standing on the middle of its bottom row.
const LIFT: String = "res://src/art/lift.png"
const LIFT_CELL: Vector2i = Vector2i(40, 30)
const LIFT_FLOOR: int = 26
const LIFT_FRAME: String = "res://src/art/liftframe.png"
const LIFT_FRAME_CELL: Vector2i = Vector2i(48, 44)
## The conveyor belt (spec 06 §5): its band (slides along while it runs) over its frame, both tiles
## that repeat sideways, and the drum at each end (two pictures: it spins).
const BELT: String = "res://src/art/belt.png"
const BELT_TILE: Vector2i = Vector2i(8, 4)
const BELT_FRAME: String = "res://src/art/beltframe.png"
const BELT_FRAME_TILE: Vector2i = Vector2i(8, 4)
const BELT_DRUM: String = "res://src/art/beltdrum.png"
const BELT_DRUM_CELL: Vector2i = Vector2i(8, 8)
## The crank on the start drum of the hand-cranked belt (spec 07 §6): four pictures, a quarter turn
## each, the hub in the middle of each.
const BELT_CRANK: String = "res://src/art/beltcrank.png"
const BELT_CRANK_CELL: Vector2i = Vector2i(12, 12)
## The junk pipe (spec 07 §6): a glass tube standing (repeats downwards) and lying (sideways).
const PIPE: String = "res://src/art/pipe.png"
const PIPE_TILE: Vector2i = Vector2i(10, 8)
const PIPE_SIDE: String = "res://src/art/pipeside.png"
const PIPE_SIDE_TILE: Vector2i = Vector2i(8, 10)

const SHEETS: PackedStringArray = [
	FOREMAN,
	BELT,
	BELT_FRAME,
	BELT_DRUM,
	BELT_CRANK,
	PIPE,
	PIPE_SIDE,
	LADDER,
	GRATE,
	STRUT,
	POST,
	HEADFRAME,
	LIFT,
	LIFT_FRAME,
	BASE_LIFT,
	BASE_LIFT_TOP,
	RACCOONS,
	BEAR,
	GOLEM,
	CART,
	BUNDLE,
	PUFF,
	TRUCK,
	TRUCK_BED,
	DIGGER,
	DIGGER_ARM,
	BUCKET,
	CATAPULT,
	CATAPULT_ARM,
	PRESS,
	FIRE,
	WOODPILE,
	LIGHTS,
	MUSEUM,
	PEDESTAL,
	DIAMOND,
	THINGS,
	HEAVY,
	CLOCK,
	SPARKLE,
	SHADES,
	PILE,
	SKY,
	STARS,
	SUN,
	HEAPS,
	GROUND,
	ROAD,
	FONT,
	UI_FRAMES,
	ICONS,
	NODES,
	TREE_ICONS,
	MILESTONES,
	BIG_NODES,
]

## The raccoons, the bear and the golem, each laid out as a `Sheet`.
static var raccoon_sheet: Sheet = Sheet.new(
	RACCOONS,
	RACCOON_CELL,
	RACCOON_FOOT,
	_every_anim(),
	Kind.size(),
	KIND_COLOURS,
	1.0,
	true,
	FRAMES
)
static var bear_sheet: Sheet = Sheet.new(
	BEAR, BEAR_CELL, BEAR_FOOT, BEAR_ANIMS, 1, [BEAR_COLOUR], BIG_DOT, true, BIG_FRAMES
)
## The golem looks at the player whichever way it walks: it is never mirrored.
static var golem_sheet: Sheet = Sheet.new(
	GOLEM, GOLEM_CELL, GOLEM_FOOT, GOLEM_ANIMS, 1, [GOLEM_COLOUR], BIG_DOT, false, BIG_FRAMES, 1
)
static var _images: Dictionary[String, Image] = {}
static var _textures: Dictionary[String, Texture2D] = {}


static func texture(sheet: String) -> Texture2D:
	if not _textures.has(sheet):
		_textures[sheet] = load(sheet)
	return _textures[sheet]


static func image(sheet: String) -> Image:
	if not _images.has(sheet):
		_images[sheet] = texture(sheet).get_image()
	return _images[sheet]


## The frame number (left to right, top to bottom) of a raccoon's animation; `step` counts on and
## wraps around the animation's frames.
static func raccoon_frame(kind: Kind, anim: Anim, step: int) -> int:
	return raccoon_sheet.frame(kind, anim, step)


## Every animation, in the order of `Anim`: the rows of each raccoon kind.
static func _every_anim() -> PackedInt32Array:
	var all: PackedInt32Array = []
	for anim: int in Anim.size():
		all.append(anim)
	return all


## The sprite of a building of the base, standing on its position (the middle of its foot).
static func building(kind: StringName) -> Sprite2D:
	var info: Array = BUILDINGS[kind]
	return part(info[0], info[1], building_foot(kind), building_columns(kind), 2)


static func building_foot(kind: StringName) -> Vector2i:
	var cell: Vector2i = BUILDINGS[kind][1]
	return Vector2i(cell.x / 2, cell.y - 1)


## How many cells a building's sheet has in a row: its frames, or the build steps if more.
static func building_columns(kind: StringName) -> int:
	return maxi(BUILDINGS[kind][2], BUILD_STEPS)


## Where the diamonds come out of the press of this level, in art pixels from its foot.
static func press_chute(level: int) -> Vector2i:
	return Vector2i(-PRESS_WIDTHS[level] / 2 - 4, -4)


## A sprite showing cells of `cell` from `sheet` (`columns` x `rows` of them), the cells' `anchor` on
## its position, an art pixel `ART` wide.
static func part(
	sheet: String, cell: Vector2i, anchor: Vector2i, columns: int, rows: int
) -> Sprite2D:
	var picture: Sprite2D = Sprite2D.new()
	picture.texture = texture(sheet)
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.hframes = columns
	picture.vframes = rows
	picture.centered = false
	picture.offset = -Vector2(anchor)
	picture.scale = Vector2.ONE * ART
	assert(picture.texture.get_size() == Vector2(cell * Vector2i(columns, rows)), sheet)
	return picture


## Which of `count` pictures drawn at even steps from `angles.x` to `angles.y` is closest to `angle`.
static func angle_picture(angle: float, angles: Vector2, count: int) -> int:
	var share: float = (angle - angles.x) / (angles.y - angles.x)
	return clampi(roundi(share * (count - 1)), 0, count - 1)


## The angle the `index`th of those pictures shows.
static func picture_angle(index: int, angles: Vector2, count: int) -> float:
	return lerpf(angles.x, angles.y, float(index) / (count - 1))


## The cell of a picture of the things sheet, by its name in `THING_PICTURES`.
static func thing_cell(picture: String) -> Rect2i:
	var column: int = THING_PICTURES.find(picture)
	assert(column >= 0, "no picture called %s" % picture)
	return Rect2i(column * THING_CELL, 0, THING_CELL, THING_CELL)


## A find's own mountain picture, for the screen (the find message, the statue list).
static func find_picture(kind: StringName) -> AtlasTexture:
	var made: AtlasTexture = AtlasTexture.new()
	made.atlas = texture(THINGS)
	made.region = Rect2(thing_cell("find_%s" % kind))
	return made


## The cell of a heavy thing's picture.
static func heavy_cell(picture: String) -> Rect2i:
	return Rect2i(HEAVY_PICTURES.find(picture) * HEAVY_CELL, 0, HEAVY_CELL, HEAVY_CELL)


## The palette colour `steps` darker (see `SHADES`); a colour outside the palette stays as it is.
static func shade(colour: Color, steps: int) -> Color:
	var column: int = PALETTE.find(colour.to_html(false))
	if column < 0 or steps <= 0:
		return colour
	return image(SHADES).get_pixel(column, mini(steps, SHADE_STEPS - 1))


## The pixels of `cell` on `sheet` as one mesh of squares `ART` wide, centred on the cell's middle:
## each run of same-coloured pixels in a row is one rectangle. Empty pixels are left out. Each
## corner carries its pixel's palette colour (UV.x, for darkening) and its `Edge` (UV.y).
static func mesh_of(sheet: String, cell: Rect2i) -> ArrayMesh:
	var picture: Image = image(sheet)
	var points: PackedVector2Array = []
	var colors: PackedColorArray = []
	var uvs: PackedVector2Array = []
	var middle: Vector2 = Vector2(cell.size) / 2.0
	for y: int in cell.size.y:
		var x: int = 0
		while x < cell.size.x:
			var colour: Color = picture.get_pixel(cell.position.x + x, cell.position.y + y)
			var edge: Edge = _edge(picture, cell, x, y)
			var run: int = 1
			while (
				edge == Edge.NONE
				and x + run < cell.size.x
				and picture.get_pixel(cell.position.x + x + run, cell.position.y + y) == colour
				and _edge(picture, cell, x + run, y) == Edge.NONE
			):
				run += 1
			if colour.a > 0.5:
				var top_left: Vector2 = (Vector2(x, y) - middle) * ART
				var bottom_right: Vector2 = (Vector2(x + run, y + 1) - middle) * ART
				var corners: Array[Vector2] = [
					top_left,
					Vector2(bottom_right.x, top_left.y),
					bottom_right,
					Vector2(top_left.x, bottom_right.y),
				]
				var uv: Vector2 = Vector2(
					(PALETTE.find(colour.to_html(false)) + 0.5) / PALETTE.size(), edge / 2.0
				)
				for corner: int in [0, 1, 2, 0, 2, 3]:
					points.append(corners[corner])
					colors.append(colour)
					uvs.append(uv)
			x += run
	return ThingMesh.to_mesh(points, colors, uvs)


## How many pixels of `cell` are drawn.
static func coverage(sheet: String, cell: Rect2i) -> int:
	var used: int = 0
	var picture: Image = image(sheet)
	for y: int in cell.size.y:
		for x: int in cell.size.x:
			used += int(_seen(picture, cell, x, y))
	return used


## The colour most pixels of `cell` have: what the thing looks like from far away.
static func main_colour(sheet: String, cell: Rect2i) -> Color:
	var picture: Image = image(sheet)
	var counts: Dictionary[Color, int] = {}
	for y: int in cell.size.y:
		for x: int in cell.size.x:
			var colour: Color = picture.get_pixel(cell.position.x + x, cell.position.y + y)
			# The outline is the same for every thing; it says nothing about its colour.
			if colour.a > 0.5 and colour.to_html(false) != "181425":
				counts[colour] = counts.get(colour, 0) + 1
	var best: Color = Color.BLACK
	var most: int = 0
	for colour: Color in counts:
		if counts[colour] > most:
			most = counts[colour]
			best = colour
	return best


## True when the pixel at (x, y) of `cell` is drawn; outside the cell nothing is.
static func _seen(picture: Image, cell: Rect2i, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= cell.size.x or y >= cell.size.y:
		return false
	return picture.get_pixel(cell.position.x + x, cell.position.y + y).a > 0.5


## Which edge facing the sun this pixel is on: every other pixel of the top edge, then of the
## left edge.
static func _edge(picture: Image, cell: Rect2i, x: int, y: int) -> Edge:
	if (x + y) % 2 == 1 or not _seen(picture, cell, x, y):
		return Edge.NONE
	if not _seen(picture, cell, x, y - 1):
		return Edge.TOP
	if not _seen(picture, cell, x - 1, y):
		return Edge.LEFT
	return Edge.NONE


## How a sheet of animated pictures is laid out: one cell per frame, `columns` to a row; for
## each kind a row per animation of `anims` (frames from the left), then `extra_rows` of pictures
## laid over the others. The feet stand at `foot` in every cell.
class Sheet:
	extends RefCounted

	var path: String
	var cell: Vector2i
	var foot: Vector2i
	## The animations it has, in the order of its rows.
	var anims: PackedInt32Array
	var kinds: int
	var extra_rows: int
	## Far away: the colour of each kind's dot, and how many times as big as a raccoon's it is.
	var colours: PackedStringArray
	var dot_scale: float
	## True when a picture is mirrored to face the way it walks.
	var flips: bool
	## How many frames each animation has (indexed by `Anim`), and cells to a row: as many as the
	## longest animation of the table has (the bear and golem sheets share theirs).
	var frames: PackedInt32Array
	var columns: int

	func _init(
		new_path: String,
		new_cell: Vector2i,
		new_foot: Vector2i,
		new_anims: PackedInt32Array,
		new_kinds: int,
		new_colours: PackedStringArray,
		new_dot_scale: float,
		new_flips: bool,
		new_frames: PackedInt32Array,
		new_extra_rows: int = 0
	) -> void:
		path = new_path
		cell = new_cell
		foot = new_foot
		anims = new_anims
		kinds = new_kinds
		colours = new_colours
		dot_scale = new_dot_scale
		flips = new_flips
		frames = new_frames
		columns = 0
		for count: int in new_frames:
			columns = maxi(columns, count)
		extra_rows = new_extra_rows

	func rows() -> int:
		return kinds * anims.size() + extra_rows

	func has(anim: Anim) -> bool:
		return anims.has(anim)

	## The frame number (left to right, top to bottom) of `kind` playing `anim`; `step` counts on
	## and wraps around the animation's frames.
	func frame(kind: int, anim: Anim, step: int) -> int:
		assert(has(anim), "%s has no animation %d" % [path, anim])
		var row: int = kind * anims.size() + anims.find(anim)
		return row * columns + posmod(step, frames[anim])

	## How many frames `anim` has.
	func count(anim: Anim) -> int:
		return frames[anim]

	## The frame number of the `index`th picture of the extra rows.
	func extra(index: int) -> int:
		return kinds * anims.size() * columns + index
