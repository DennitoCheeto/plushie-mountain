class_name Tune
extends RefCounted
## Plays a `TuneSong` into one sound, lo-fi (spec 09 §8): slow warm chords on soft keys, a round
## bass, a soft melody with an echo, a quiet drum beat with swing and a little record crackle, all
## made by the game's own sound maker (`Synth`).

const BEATS_PER_BAR: int = 4
## How late the off-beat comes: 0.5 would be straight, two thirds a full shuffle.
const SWING: float = 0.6
## The drums wait this many bars, the melody this many.
const DRUMS_FROM_BAR: int = 2
const MELODY_FROM_BAR: int = 4
## Seconds the last notes ring on after the last bar.
const TAIL: float = 2.0
## The loudest sample of the finished tune.
const PEAK: float = 0.8

const KEYS_LOUD: float = 0.075
const BASS_LOUD: float = 0.2
const LEAD_LOUD: float = 0.13
const KICK_LOUD: float = 0.34
const SNARE_LOUD: float = 0.13
const HAT_LOUD: float = 0.04
const CRACKLE_LOUD: float = 0.012
## How much of each new sample gets through: lower is duller and warmer.
const WARMTH: float = 0.45
## The melody's echo: after this many beats, this much quieter.
const ECHO_BEATS: float = 0.75
const ECHO_LOUD: float = 0.32


## The whole tune, or its first `bars` bars.
static func play(song: TuneSong, bars: int = 0) -> AudioStreamWAV:
	var mix: PackedFloat32Array = samples(song, bars if bars > 0 else song.bars)
	var data: PackedByteArray = PackedByteArray()
	data.resize(mix.size() * 2)
	for i: int in mix.size():
		data.encode_s16(i * 2, int(mix[i] * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = Synth.RATE
	wav.stereo = false
	wav.data = data
	return wav


## Where a beat falls in seconds, the off-beats a little late.
static func seconds_at(song: TuneSong, beat: float) -> float:
	var whole: float = floorf(beat)
	var part: float = beat - whole
	var swung: float = part * SWING * 2.0
	if part > 0.5:
		swung = SWING + (part - 0.5) * (1.0 - SWING) * 2.0
	return (whole + swung) * 60.0 / song.bpm


## The first `bars` bars as samples, the loudest at `PEAK`.
static func samples(song: TuneSong, bars: int) -> PackedFloat32Array:
	var beat: float = 60.0 / song.bpm
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(int((bars * BEATS_PER_BAR * beat + TAIL) * Synth.RATE))
	for bar: int in bars:
		var start: float = bar * BEATS_PER_BAR
		_chord(mix, song, song.chords[bar % song.chords.size()], start)
		if bar >= DRUMS_FROM_BAR:
			_drums(mix, song, start)
		if bar >= MELODY_FROM_BAR and bar % 4 == 0:
			_phrase(mix, song, start, bars)
	_crackle(mix)
	_finish(mix)
	return mix


## The bar's chord: the keys on the first beat and again, softer, before the third; the bass under it.
static func _chord(
	mix: PackedFloat32Array, song: TuneSong, chord: PackedInt32Array, start: float
) -> void:
	var beat: float = 60.0 / song.bpm
	for i: int in range(1, chord.size()):
		# Rolled: each note of the chord a touch after the one below.
		var roll: float = (i - 1) * 0.018
		_keys(mix, seconds_at(song, start) + roll, chord[i], beat * 2.4, KEYS_LOUD)
		_keys(mix, seconds_at(song, start + 2.5) + roll, chord[i], beat * 1.4, KEYS_LOUD * 0.55)
	_bass(mix, seconds_at(song, start), chord[0], beat * 1.8)
	_bass(mix, seconds_at(song, start + 2.5), chord[0], beat * 1.2)


static func _drums(mix: PackedFloat32Array, song: TuneSong, start: float) -> void:
	for kick: float in [0.0, 2.5]:
		_kick(mix, seconds_at(song, start + kick))
	for snare: float in [1.0, 3.0]:
		_snare(mix, seconds_at(song, start + snare))
	for i: int in BEATS_PER_BAR * 2:
		var loud: float = HAT_LOUD * (1.0 if i % 2 == 0 else 0.6)
		_hat(mix, seconds_at(song, start + i * 0.5), loud)


## Four bars of melody from the beat `start`: the tune and its answer take turns.
static func _phrase(mix: PackedFloat32Array, song: TuneSong, start: float, bars: int) -> void:
	var turn: int = int(start / (BEATS_PER_BAR * 4)) - 1
	var notes: Array[Vector3] = song.melody if turn % 2 == 0 else song.answer
	var beat: float = 60.0 / song.bpm
	for note: Vector3 in notes:
		if start + note.x >= bars * BEATS_PER_BAR:
			continue
		var at: float = seconds_at(song, start + note.x)
		_lead(mix, at, int(note.y), note.z * beat, LEAD_LOUD)
		_lead(mix, at + ECHO_BEATS * beat, int(note.y), note.z * beat, LEAD_LOUD * ECHO_LOUD)


## A soft electric piano: a sine with a little bell on top, slowly wavering like an old tape.
static func _keys(
	mix: PackedFloat32Array, at: float, note: int, length: float, loud: float
) -> void:
	var hz: float = Synth.midi_hz(note)
	var from: int = int(at * Synth.RATE)
	for i: int in mini(int(length * Synth.RATE), mix.size() - from):
		var t: float = float(i) / Synth.RATE
		var phase: float = hz * t + 0.12 * Synth.sine((at + t) * 0.7)
		var tone: float = Synth.sine(phase)
		tone += 0.25 * Synth.sine(phase * 2.0) * exp(-t * 4.0)
		tone += 0.08 * Synth.sine(phase * 4.0) * exp(-t * 9.0)
		mix[from + i] += tone * loud * _shape(t, length, 0.012, 1.1)


static func _bass(mix: PackedFloat32Array, at: float, note: int, length: float) -> void:
	var hz: float = Synth.midi_hz(note)
	var from: int = int(at * Synth.RATE)
	for i: int in mini(int(length * Synth.RATE), mix.size() - from):
		var t: float = float(i) / Synth.RATE
		var tone: float = Synth.sine(hz * t) + 0.2 * Synth.triangle(hz * 2.0 * t)
		mix[from + i] += tone * BASS_LOUD * _shape(t, length, 0.02, 1.2)


## The melody's voice: a soft triangle with a gentle vibrato that comes in late.
static func _lead(
	mix: PackedFloat32Array, at: float, note: int, length: float, loud: float
) -> void:
	var hz: float = Synth.midi_hz(note)
	var from: int = int(at * Synth.RATE)
	for i: int in mini(int((length + 0.15) * Synth.RATE), mix.size() - from):
		var t: float = float(i) / Synth.RATE
		var waver: float = 0.18 * Synth.sine(t * 5.0) * clampf((t - 0.2) * 3.0, 0.0, 1.0)
		var phase: float = hz * t + waver
		var tone: float = 0.6 * Synth.sine(phase) + 0.4 * Synth.triangle(phase)
		mix[from + i] += tone * loud * _shape(t, length + 0.15, 0.03, 0.9)


static func _kick(mix: PackedFloat32Array, at: float) -> void:
	var from: int = int(at * Synth.RATE)
	for i: int in mini(int(0.25 * Synth.RATE), mix.size() - from):
		var t: float = float(i) / Synth.RATE
		var tone: float = Synth.sine(Synth.sweep(t, 120.0, 45.0, 0.08))
		mix[from + i] += tone * KICK_LOUD * _shape(t, 0.25, 0.004, 14.0)


## A brushed snare: dulled noise with a little body.
static func _snare(mix: PackedFloat32Array, at: float) -> void:
	var from: int = int(at * Synth.RATE)
	var dulled: float = 0.0
	for i: int in mini(int(0.2 * Synth.RATE), mix.size() - from):
		var t: float = float(i) / Synth.RATE
		dulled += (Synth.noise(at + t) - dulled) * 0.5
		var tone: float = dulled + 0.4 * Synth.sine(190.0 * t) * exp(-t * 30.0)
		mix[from + i] += tone * SNARE_LOUD * _shape(t, 0.2, 0.003, 20.0)


static func _hat(mix: PackedFloat32Array, at: float, loud: float) -> void:
	var from: int = int(at * Synth.RATE)
	var last: float = 0.0
	for i: int in mini(int(0.06 * Synth.RATE), mix.size() - from):
		var t: float = float(i) / Synth.RATE
		var noise: float = Synth.noise(at * 3.0 + t)
		# The difference between two samples keeps only the hiss.
		mix[from + i] += (noise - last) * 0.5 * loud * _shape(t, 0.06, 0.001, 60.0)
		last = noise


## A record's soft hiss with a pop now and then.
static func _crackle(mix: PackedFloat32Array) -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 9
	var pop: float = 0.0
	for i: int in mix.size():
		if dice.randf() < 4.0 / Synth.RATE:
			pop = dice.randf_range(-6.0, 6.0)
		mix[i] += (dice.randf_range(-0.35, 0.35) + pop) * CRACKLE_LOUD
		pop *= 0.7


## Makes it warm (the highs dulled), fades the very start and end, and sets the loudest to `PEAK`.
static func _finish(mix: PackedFloat32Array) -> void:
	var warm: float = 0.0
	var loudest: float = 0.0
	var fade: int = int(TAIL * Synth.RATE)
	for i: int in mix.size():
		warm += (mix[i] - warm) * WARMTH
		var ends: float = minf(1.0, float(i) / (0.05 * Synth.RATE))
		ends = minf(ends, float(mix.size() - 1 - i) / fade)
		mix[i] = warm * ends
		loudest = maxf(loudest, absf(mix[i]))
	if loudest > 0.0:
		for i: int in mix.size():
			mix[i] *= PEAK / loudest


## A note's loudness at `t` of `length` seconds: a quick rise, a slow fall, and no click at the end.
static func _shape(t: float, length: float, attack: float, decay: float) -> float:
	return Synth.pluck(t, attack, decay) * clampf((length - t) / 0.04, 0.0, 1.0)
