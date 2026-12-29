class_name Sounds
extends Node
## Every sound of the toy, made in code (no audio files).

signal played(sound: StringName)

const SOFT: StringName = &"soft"
const WOOD: StringName = &"wood"
const METAL: StringName = &"metal"
const FOUND: StringName = &"found"
const DONE: StringName = &"done"
const THUD: StringName = &"thud"
## The grandfather clock strikes: three deep bongs.
const CLOCK: StringName = &"clock"
const CLOCK_STRIKES: int = 3
const CLOCK_APART: float = 0.62
## A truck's horn: two short toots.
const HONK: StringName = &"honk"
## A new node pops up in the skill tree.
const POP: StringName = &"pop"
const VOICES: int = 10

static var _bank: Dictionary[StringName, AudioStreamWAV] = {}

var gate: SoundGate = SoundGate.new()
## How loud everything is (Options), 0 to 1.
var volume: float = Options.START_VOLUME

var _players: Array[AudioStreamPlayer] = []
var _next: int = 0


static func of_stuff(stuff: ThingKind.Stuff) -> StringName:
	match stuff:
		ThingKind.Stuff.SOFT:
			return SOFT
		ThingKind.Stuff.WOOD:
			return WOOD
		_:
			return METAL


static func stream(sound: StringName) -> AudioStreamWAV:
	if _bank.is_empty():
		_bank[SOFT] = Synth.render(0.14, _soft)
		_bank[WOOD] = Synth.render(0.13, _wood)
		_bank[METAL] = Synth.render(0.35, _metal)
		_bank[FOUND] = Synth.render(0.6, _chime.bind([72, 76, 79, 84]))
		_bank[DONE] = Synth.render(1.3, _chime.bind([67, 72, 76, 79, 76, 79, 84]))
		_bank[THUD] = Synth.render(0.45, _thud)
		_bank[CLOCK] = Synth.render(CLOCK_APART * CLOCK_STRIKES + 1.2, _bong)
		_bank[HONK] = Synth.render(0.5, _honk)
		_bank[POP] = Synth.render(0.16, _pop)
	return _bank[sound]


func _ready() -> void:
	for i: int in VOICES:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


## A thing of this material was touched or landed; `strength` 0..1 sets how loud.
func bump(stuff: ThingKind.Stuff, strength: float) -> void:
	var sound: StringName = of_stuff(stuff)
	if not gate.allow(sound, Time.get_ticks_msec() / 1000.0):
		return
	_play(sound, linear_to_db(clampf(strength, 0.15, 1.0)) - 8.0, randf_range(0.85, 1.15))


## A deep thud: a big gremlin's hit or a golem's stomp; `strength` 0..1 sets how loud.
func thud(strength: float) -> void:
	if not gate.allow(THUD, Time.get_ticks_msec() / 1000.0):
		return
	_play(THUD, linear_to_db(clampf(strength, 0.15, 1.0)) - 4.0, randf_range(0.85, 1.1))


## A truck's horn as it sets off with a full bed.
func honk() -> void:
	if not gate.allow(HONK, Time.get_ticks_msec() / 1000.0):
		return
	_play(HONK, -12.0, randf_range(0.92, 1.08))


## A node pops up in the skill tree; several in a row each sound a little different.
func pop() -> void:
	if gate.allow(POP, Time.get_ticks_msec() / 1000.0):
		_play(POP, -9.0, randf_range(0.94, 1.12))


## A moment that must always be heard (a find, the end of a round).
func cheer(sound: StringName) -> void:
	_play(sound, -6.0, 1.0)


func _play(sound: StringName, volume_db: float, pitch: float) -> void:
	var player: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	player.stream = stream(sound)
	player.volume_db = volume_db + linear_to_db(maxf(volume, 0.0001))
	player.pitch_scale = pitch
	player.play()
	played.emit(sound)


## A muffled cloth "fump": slow noise over a low tone.
static func _soft(t: float) -> float:
	var rustle: float = Synth.noise(floorf(t * 1400.0) / 1400.0) * 0.45
	return (rustle + Synth.sine(t * 110.0) * 0.6) * Synth.pluck(t, 0.012, 34.0)


## A short hollow knock.
static func _wood(t: float) -> float:
	var knock: float = Synth.triangle(t * 330.0) * 0.6 + Synth.sine(t * 790.0) * 0.3
	return knock * Synth.pluck(t, 0.002, 42.0)


## A bright little "tink" that rings for a moment.
static func _metal(t: float) -> float:
	var ring: float = Synth.sine(t * 1720.0) + Synth.sine(t * 2610.0) * 0.6
	return ring * 0.3 * Synth.pluck(t, 0.001, 13.0)


## A low boom that drops in pitch, with a little rumble of noise.
static func _thud(t: float) -> float:
	var boom: float = Synth.sine(Synth.sweep(t, 130.0, 45.0, 0.25))
	var rumble: float = Synth.noise(floorf(t * 600.0) / 600.0) * 0.3
	return (boom * 0.9 + rumble) * Synth.pluck(t, 0.004, 9.0)


## Two short toots of a horn: two notes a third apart, a bit buzzy.
static func _honk(t: float) -> float:
	var toot: float = fmod(t, 0.24)
	var envelope: float = minf(1.0, toot / 0.01) * clampf((0.18 - toot) / 0.03, 0.0, 1.0)
	var tone: float = Synth.square(t * 311.0) * 0.5 + Synth.square(t * 392.0) * 0.5
	return (tone * 0.6 + Synth.sine(t * 155.0) * 0.4) * envelope * 0.3


## A short bubble "plop" that jumps up in pitch.
static func _pop(t: float) -> float:
	return Synth.sine(Synth.sweep(t, 380.0, 980.0, 0.07)) * Synth.pluck(t, 0.003, 26.0)


## A big bell, struck a few times: a low tone with the bright, out-of-tune partials of a bell.
static func _bong(t: float) -> float:
	var value: float = 0.0
	for strike: int in CLOCK_STRIKES:
		var since: float = t - strike * CLOCK_APART
		if since < 0.0:
			continue
		var hz: float = Synth.midi_hz(50.0)
		var ring: float = Synth.sine(since * hz) * Synth.pluck(since, 0.004, 2.2)
		ring += Synth.sine(since * hz * 2.0) * 0.5 * Synth.pluck(since, 0.003, 3.5)
		ring += Synth.sine(since * hz * 2.76) * 0.35 * Synth.pluck(since, 0.002, 6.0)
		ring += Synth.sine(since * hz * 5.4) * 0.2 * Synth.pluck(since, 0.001, 11.0)
		value += ring * 0.32
	return value


## Notes one after another, each ringing out.
static func _chime(t: float, notes: Array) -> float:
	var value: float = 0.0
	for i: int in notes.size():
		var since: float = t - i * 0.09
		if since >= 0.0:
			var note: float = notes[i]
			var tone: float = Synth.sine(since * Synth.midi_hz(note))
			value += tone * Synth.pluck(since, 0.005, 7.0) * 0.28
	return value
