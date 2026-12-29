// Makes the game's 8-bit tunes in code (spec 09 §8): four voices like an old console (two pulse
// waves, a stepped triangle for the bass, noise for the drums), each song with its own sound, beat,
// tempo and form. A song always comes out the same. Writes 8-bit mono WAV files.
//
//   node tools/sound/chiptune.js <folder>
'use strict';
const fs = require('fs');
const path = require('path');

const RATE = 22050;

// ---------------------------------------------------------------- notes and chords
const NAMES = { C: 0, 'C#': 1, D: 2, Eb: 3, E: 4, F: 5, 'F#': 6, G: 7, 'G#': 8, Ab: 8, A: 9, Bb: 10, B: 11 };
const SHAPES = { '': [0, 4, 7], m: [0, 3, 7], 7: [0, 4, 7, 10], m7: [0, 3, 7, 10], maj7: [0, 4, 7, 11] };
const midi = (name) => { const m = /^([A-G][#b]?)(\d)$/.exec(name); return NAMES[m[1]] + 12 * (Number(m[2]) + 1); };
const chordOf = (name) => { const m = /^([A-G][#b]?)(.*)$/.exec(name); return { root: NAMES[m[1]], shape: SHAPES[m[2]] }; };
const hz = (n) => 440 * Math.pow(2, (n - 69) / 12);

// ---------------------------------------------------------------- the songs
// A melody bar is eight eighths: a note, "." holds the note before, "-" is a rest.
// form: [part, bars]; a part's bars take the part's chords and melody in turn.
const SONGS = [
  {
    id: 'tune-1-junkyard-morning', title: 'Junkyard Morning', bpm: 100, shift: -5, swing: 0.0, duty: 0.25, arp: 16, drums: 'march',
    form: [['intro', 4], ['a', 8], ['b', 8], ['a', 8], ['outro', 2]],
    parts: {
      intro: { chords: ['C', 'G', 'Am', 'F'], melody: ['- - - - - - - -', '- - - - - - - -', '- - - - - - - -', '- - - - - - G4 B4'] },
      a: {
        chords: ['C', 'G', 'Am', 'F', 'C', 'G', 'F', 'C'],
        melody: ['C5 . E5 G5 . E5 C5 .', 'D5 . G5 . B4 . D5 .', 'C5 . E5 A5 . G5 E5 .', 'F5 . E5 D5 C5 . A4 .',
          'C5 . E5 G5 . E5 G5 .', 'B5 . A5 G5 . D5 G5 .', 'A5 . G5 F5 . E5 D5 .', 'C5 . . . - . G4 B4'],
      },
      b: {
        chords: ['F', 'G', 'Em', 'Am', 'F', 'G', 'C', 'G7'],
        melody: ['A5 . . F5 A5 . C6 .', 'B5 . . G5 D5 . G5 .', 'G5 . E5 . B4 . E5 G5', 'A5 . . . E5 . C5 .',
          'F5 . A5 . C6 . A5 .', 'D6 . B5 . G5 . B5 .', 'C6 . . G5 E5 . G5 .', 'F5 . D5 . B4 . D5 .'],
      },
      outro: { chords: ['F', 'C'], melody: ['A4 . C5 . F5 . E5 D5', 'C5 . . . . . . .'] },
    },
  },
  {
    id: 'tune-2-scrap-shuffle', title: 'Scrap Shuffle', bpm: 112, shift: -4, swing: 0.3, duty: 0.25, arp: 8, drums: 'shuffle',
    form: [['intro', 4], ['a', 8], ['b', 8], ['a', 8], ['outro', 2]],
    parts: {
      intro: { chords: ['Dm7', 'Dm7', 'G7', 'G7'], melody: ['- - - - - - - -', '- - - - - - - -', '- - - - - - - -', '- - - - A4 C5 D5 -'] },
      a: {
        chords: ['Dm7', 'G7', 'Dm7', 'G7', 'F', 'C', 'Dm7', 'Am7'],
        melody: ['D5 - F5 D5 - A4 C5 D5', '- - B4 - D5 - G4 -', 'D5 - F5 D5 - A5 G5 F5', 'G5 . . D5 - - B4 C5',
          'A5 - A5 G5 - F5 C5 -', 'G5 - E5 - C5 - E5 G5', 'F5 - D5 F5 - A5 - F5', 'E5 . . . - A4 C5 -'],
      },
      b: {
        chords: ['Bb', 'F', 'C', 'Dm', 'Bb', 'F', 'G7', 'A7'],
        melody: ['F5 . . D5 F5 . Bb5 .', 'A5 . . F5 C5 . . .', 'G5 . E5 G5 - C6 - G5', 'A5 . . . F5 - D5 -',
          'F5 - F5 G5 - F5 D5 -', 'C5 - F5 - A5 - C6 -', 'B5 . G5 . D5 . F5 .', 'E5 . C#5 . A4 - A4 C5'],
      },
      outro: { chords: ['G7', 'Dm7'], melody: ['B4 - D5 - F5 - G5 -', 'D5 . . . - - D4 -'] },
    },
  },
  {
    id: 'tune-3-conveyor-hop', title: 'Conveyor Hop', bpm: 108, shift: -5, swing: 0.15, duty: 0.5, arp: 8, drums: 'march',
    form: [['intro', 4], ['a', 8], ['b', 8], ['a', 8], ['outro', 2]],
    parts: {
      intro: { chords: ['G', 'G', 'C', 'D'], melody: ['- - - - - - - -', '- - - - - - - -', '- - - - - - - -', '- - - - D4 - F#4 -'] },
      a: {
        chords: ['G', 'C', 'G', 'D', 'G', 'C', 'D', 'G'],
        melody: ['G4 - B4 - D5 . B4 -', 'C5 - E5 - C5 . - .', 'G4 - B4 - D5 . E5 D5', 'A4 . . . - . D4 -',
          'G4 - B4 - D5 . B4 -', 'C5 - E5 - G5 . E5 -', 'F#5 . E5 . D5 . A4 .', 'G4 . . . - - - -'],
      },
      b: {
        chords: ['Em', 'C', 'G', 'D', 'Em', 'C', 'Am', 'D'],
        melody: ['E5 . . D5 B4 . . .', 'C5 . . B4 G4 . . .', 'B4 . D5 . G5 . . D5', 'F#5 . E5 . D5 . . .',
          'E5 . . G5 E5 . B4 .', 'C5 . . E5 C5 . G4 .', 'A4 . C5 . E5 . C5 .', 'D5 . . . - . D4 F#4'],
      },
      outro: { chords: ['D', 'G'], melody: ['A4 - C5 - B4 - A4 -', 'G4 . . . . . . .'] },
    },
  },
];

// ---------------------------------------------------------------- the voices
function add(buf, at, sec, voice) {
  const from = Math.round(at * RATE), n = Math.round(sec * RATE);
  for (let i = 0; i < n && from + i < buf.length; i++) buf[from + i] += voice(i / RATE, sec);
}
// A short rise and fall so that nothing clicks.
const edge = (t, sec) => Math.min(1, t / 0.004, (sec - t) / 0.012);

function pulse(f, duty, gain, { vibrato = 0, decay = 0 } = {}) {
  let phase = 0;
  return (t, sec) => {
    const wob = t > 0.18 ? Math.sin(2 * Math.PI * 5.5 * t) * vibrato : 0;
    phase = (phase + (f * (1 + wob)) / RATE) % 1;
    return (phase < duty ? 1 - duty : -duty) * gain * (decay ? 0.45 + 0.55 * Math.exp(-t * decay) : 1) * edge(t, sec);
  };
}
// The console's triangle: sixteen steps up and down.
function triangle(f, gain) {
  let phase = 0;
  return (t, sec) => {
    phase = (phase + f / RATE) % 1;
    const tri = 1 - 4 * Math.abs(phase - 0.5);
    return (Math.round((tri + 1) * 7.5) / 7.5 - 1) * gain * edge(t, sec);
  };
}
// The console's noise: a shift register, clocked at `clock` times a second.
function noise(clock, gain, fade) {
  let reg = 1, due = 0;
  return (t, sec) => {
    due += clock / RATE;
    while (due >= 1) { due -= 1; const bit = (reg ^ (reg >> 1)) & 1; reg = (reg >> 1) | (bit << 14); }
    return (reg & 1 ? 1 : -1) * gain * Math.exp(-t * fade) * edge(t, sec);
  };
}
function kick(gain) {
  let phase = 0;
  return (t, sec) => {
    phase = (phase + (45 + 130 * Math.exp(-t * 28)) / RATE) % 1;
    return (1 - 4 * Math.abs(phase - 0.5)) * gain * Math.exp(-t * 14) * edge(t, sec);
  };
}

// Hits of one bar by eighth: [eighth, voice, seconds].
const BEATS = {
  march: () => [[0, kick(0.5), 0.2], [2, noise(5000, 0.12, 28), 0.14], [4, kick(0.5), 0.2], [6, noise(5000, 0.12, 28), 0.14],
    ...[1, 3, 5, 7].map((e) => [e, noise(16000, 0.05, 80), 0.05])],
  shuffle: () => [[0, kick(0.55), 0.2], [3, kick(0.35), 0.18], [2, noise(6000, 0.13, 24), 0.15], [6, noise(6000, 0.13, 24), 0.15],
    [4, kick(0.5), 0.2], ...[0, 1, 2, 3, 4, 5, 6, 7].map((e) => [e, noise(18000, e % 2 ? 0.055 : 0.03, 90), 0.05])],
  soft: () => [[0, kick(0.32), 0.2], [4, noise(3000, 0.06, 18), 0.2], ...[2, 6].map((e) => [e, noise(14000, 0.03, 60), 0.08])],
};

// ---------------------------------------------------------------- one song
function render(song) {
  const eighth = 60 / song.bpm / 2;
  const bars = song.form.reduce((n, p) => n + p[1], 0);
  const out = new Float32Array(Math.round((bars * 8 * eighth + 1.5) * RATE));
  // Swung: every second eighth comes late.
  const time = (bar, e) => (bar * 8 + e + (e % 2 ? song.swing : 0)) * eighth;
  let bar = 0;
  song.form.forEach(([name, count]) => {
    const part = song.parts[name];
    for (let b = 0; b < count; b++, bar++) {
      const chord = chordOf(part.chords[b % part.chords.length]);
      const calm = name === 'intro' || name === 'outro';
      // The chord, broken into a quick run of its notes.
      const steps = song.arp;
      const tones = [...chord.shape, 12];
      for (let k = 0; k < steps; k++) {
        const n = 60 + song.shift + chord.root + tones[k % tones.length];
        add(out, time(bar, (k * 8) / steps), eighth * (8 / steps) * 0.9, pulse(hz(n), 0.125, name === 'intro' ? 0.11 : 0.065, { decay: 6 }));
      }
      // The bass: root and fifth.
      const low = 36 + chord.root + (chord.root > 7 ? -12 : 0) + 12 * (chord.root < 3 ? 1 : 0);
      const walk = song.drums === 'soft' ? [[0, 3.5, 0], [4, 3.5, 7]] : [[0, 1.5, 0], [2, 1, 12], [4, 1.5, 7], [6, 1, 12]];
      for (const [e, len, up] of walk) add(out, time(bar, e), len * eighth, triangle(hz(low + up + (low + song.shift >= 31 ? song.shift : 0)), 0.3));
      if (!calm || (name === 'intro' && b >= 2)) for (const [e, voice, sec] of BEATS[song.drums]()) add(out, time(bar, e), sec, voice);
      // The tune, with a quiet echo three eighths later.
      const notes = part.melody[b % part.melody.length].split(' ');
      for (let e = 0; e < 8; e++) {
        if (notes[e] === '.' || notes[e] === '-') continue;
        let len = 1;
        while (notes[e + len] === '.') len++;
        const f = hz(midi(notes[e]) + song.shift);
        const sec = len * eighth * 0.92;
        add(out, time(bar, e), sec, pulse(f, song.duty, 0.2, { vibrato: 0.006, decay: 2.5 }));
        add(out, time(bar, e) + 3 * eighth, sec, pulse(f, song.duty, 0.055, { decay: 2.5 }));
      }
    }
  });
  return out;
}

// ---------------------------------------------------------------- the file
function wav(file, samples) {
  // Take the sharpest edge off the pulse waves, then level the loudest sample.
  let last = 0, peak = 0;
  const soft = samples.map((v) => (last += 0.45 * (v - last)));
  for (const v of soft) peak = Math.max(peak, Math.abs(v));
  const n = soft.length, b = Buffer.alloc(44 + n);
  b.write('RIFF', 0); b.writeUInt32LE(36 + n, 4); b.write('WAVE', 8); b.write('fmt ', 12);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE, 28);
  b.writeUInt16LE(1, 32); b.writeUInt16LE(8, 34); b.write('data', 36); b.writeUInt32LE(n, 40);
  for (let i = 0; i < n; i++) {
    const fade = Math.min(1, (n - i) / RATE);
    b.writeUInt8(Math.round(128 + (soft[i] / peak) * 100 * fade), 44 + i);
  }
  fs.writeFileSync(file, b);
}

const folder = process.argv[2];
if (!folder) throw new Error('usage: node tools/sound/chiptune.js <folder>');
fs.mkdirSync(folder, { recursive: true });
for (const song of SONGS) {
  const x = render(song);
  wav(path.join(folder, `${song.id}.wav`), x);
  console.log(`${song.id}: ${(x.length / RATE).toFixed(0)} s`);
}
