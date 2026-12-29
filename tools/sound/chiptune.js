// Makes the game's 8-bit tunes in code (spec 09 §8): the voices of an old console (pulse waves, a
// stepped triangle, noise) played the calm way the frog project's songs are: unhurried, a low and
// sparse tune that asks and answers, soft ninth chords, a light swung beat, a small room around it
// all. Every song has its own sound, beat and tempo, and always comes out the same.
//
//   node tools/sound/chiptune.js <folder>
'use strict';
const fs = require('fs');
const path = require('path');

const RATE = 22050;

// ---------------------------------------------------------------- notes and chords
const NAMES = { C: 0, 'C#': 1, D: 2, Eb: 3, E: 4, F: 5, 'F#': 6, G: 7, 'G#': 8, Ab: 8, A: 9, Bb: 10, B: 11 };
const SHAPES = { 7: [0, 4, 7, 10], 9: [0, 4, 7, 10, 14], m7: [0, 3, 7, 10], m9: [0, 3, 7, 10, 14], maj7: [0, 4, 7, 11], maj9: [0, 4, 7, 11, 14] };
const midi = (name) => { const m = /^([A-G][#b]?)(\d)$/.exec(name); return NAMES[m[1]] + 12 * (Number(m[2]) + 1); };
const chordOf = (name) => { const m = /^([A-G][#b]?)(.*)$/.exec(name); return { root: NAMES[m[1]], shape: SHAPES[m[2]] }; };
const hz = (n) => 440 * Math.pow(2, (n - 69) / 12);
// The chord's notes folded around middle C and a bit above, so they stay out of the bass and the tune.
const voiced = ({ root, shape }) => shape.map((s) => { let n = 48 + root + s; while (n < 53) n += 12; while (n > 69) n -= 12; return n; }).sort((a, b) => a - b);

// ---------------------------------------------------------------- the songs
// A melody bar is eight eighths: a note, "." holds the note before, "-" is a rest.
// form: [part, bars]; a part's chords go round, its melody is eight bars.
const FORM = [['intro', 4], ['a', 8], ['b', 8], ['a', 8], ['outro', 4]];
const SONGS = [
  {
    id: 'tune-1-junkyard-morning', title: 'Junkyard Morning', bpm: 80, swing: 0.22, lead: 'pluck', comp: 'stab', beat: 'boombap',
    parts: {
      a: {
        chords: ['Cmaj9', 'Am7', 'Dm9', 'G9'],
        melody: ['E4 . . G4 - . A4 .', 'C5 . . A4 . . - .', 'F4 . . A4 - . C5 .', 'B4 . A4 . G4 . . .',
          'E4 . . G4 - . A4 .', 'C5 . . E5 . . - .', 'D5 . . C5 - . A4 .', 'G4 . . . . . - .'],
      },
      b: {
        chords: ['Fmaj9', 'Em7', 'Dm9', 'G9'],
        melody: ['A4 . C5 . E5 . . .', 'D5 . B4 . G4 . . .', 'F4 . A4 . C5 . E5 .', 'D5 . . . - . - .',
          'A4 . C5 . E5 . . .', 'D5 . B4 . G4 . . .', 'F4 . A4 . C5 . A4 .', 'B4 . . . G4 . . .'],
      },
    },
  },
  {
    id: 'tune-2-scrap-shuffle', title: 'Scrap Shuffle', bpm: 92, swing: 0.08, lead: 'whistle', comp: 'strum', beat: 'bossa',
    parts: {
      a: {
        chords: ['Gm9', 'C9', 'Fmaj9', 'D7'],
        melody: ['- . D5 C5 Bb4 . A4 .', 'G4 . . . - E4 G4 .', 'A4 . . C5 . . E5 .', 'D5 . C5 . A4 . - .',
          '- . D5 C5 Bb4 . D5 .', 'E5 . . . - D5 C5 .', 'A4 . . . G4 . F4 .', 'F#4 . . . A4 . - .'],
      },
      b: {
        chords: ['Bbmaj7', 'Am7', 'Gm9', 'C9'],
        melody: ['D5 . . F5 . . D5 .', 'C5 . . E5 . . C5 .', 'Bb4 . . D5 . . Bb4 .', 'G4 . A4 . Bb4 . C5 .',
          'D5 . . F5 . . D5 .', 'C5 . . E5 . . C5 .', 'Bb4 . . A4 . . G4 .', 'G4 . . . - . - .'],
      },
    },
  },
  {
    id: 'tune-3-tin-can-stroll', title: 'Tin Can Stroll', bpm: 72, swing: 0.2, lead: 'chime', comp: 'arp', beat: 'soft',
    parts: {
      a: {
        chords: ['Dmaj9', 'Bm7', 'Gmaj7', 'A9'],
        melody: ['F#4 . A4 . - . B4 A4', 'F#4 . . . D4 . - .', 'B4 . D5 . - . B4 A4', 'A4 . . . - . - .',
          'F#4 . A4 . - . B4 A4', 'D5 . . . B4 . - .', 'B4 . A4 . F#4 . E4 .', 'E4 . . . - . - .'],
      },
      b: {
        chords: ['Gmaj7', 'F#m7', 'Em9', 'A9'],
        melody: ['B4 . . D5 . . F#5 .', 'E5 . . C#5 . . A4 .', 'G4 . . B4 . . D5 .', 'C#5 . . . A4 . . .',
          'B4 . . D5 . . F#5 .', 'E5 . . C#5 . . A4 .', 'G4 . . B4 . . A4 .', 'D4 . . . - . - .'],
      },
    },
  },
];

// ---------------------------------------------------------------- the voices
function add(buf, at, sec, voice) {
  const from = Math.round(at * RATE), n = Math.round(sec * RATE);
  for (let i = 0; i < n && from + i < buf.length; i++) buf[from + i] += voice(i / RATE, sec);
}
// A short rise and fall so that nothing clicks.
const edge = (t, sec, rise = 0.006, fall = 0.03) => Math.max(0, Math.min(1, t / rise, (sec - t) / fall));

function pulse(f, duty, gain, { decay = 0, vibrato = 0, rise = 0.006 } = {}) {
  let phase = 0;
  return (t, sec) => {
    const wob = t > 0.25 ? Math.sin(2 * Math.PI * 5 * t) * vibrato : 0;
    phase = (phase + (f * (1 + wob)) / RATE) % 1;
    return (phase < duty ? 1 - duty : -duty) * gain * Math.exp(-t * decay) * edge(t, sec, rise);
  };
}
// The console's triangle: sixteen steps up and down.
function triangle(f, gain, { decay = 0, vibrato = 0, rise = 0.01 } = {}) {
  let phase = 0;
  return (t, sec) => {
    const wob = t > 0.25 ? Math.sin(2 * Math.PI * 5 * t) * vibrato : 0;
    phase = (phase + (f * (1 + wob)) / RATE) % 1;
    const tri = 1 - 4 * Math.abs(phase - 0.5);
    return (Math.round((tri + 1) * 7.5) / 7.5 - 1) * gain * Math.exp(-t * decay) * edge(t, sec, rise);
  };
}
// The console's noise: a shift register, clocked at `clock` times a second.
function noise(clock, gain, fade) {
  let reg = 1, due = 0;
  return (t, sec) => {
    due += clock / RATE;
    while (due >= 1) { due -= 1; const bit = (reg ^ (reg >> 1)) & 1; reg = (reg >> 1) | (bit << 14); }
    return (reg & 1 ? 1 : -1) * gain * Math.exp(-t * fade) * edge(t, sec, 0.002, 0.01);
  };
}
function kick(gain) {
  let phase = 0;
  return (t, sec) => {
    phase = (phase + (45 + 80 * Math.exp(-t * 30)) / RATE) % 1;
    return Math.sin(2 * Math.PI * phase) * gain * Math.exp(-t * 10) * edge(t, sec, 0.002, 0.02);
  };
}

// The tune's instruments: how long a note sounds and its voices.
const LEADS = {
  pluck: (out, at, sec, f) => { add(out, at, sec, pulse(f, 0.25, 0.14, { decay: 3.5 })); add(out, at, sec, triangle(f, 0.16, { decay: 1.5 })); },
  whistle: (out, at, sec, f) => { add(out, at, sec, triangle(f, 0.27, { vibrato: 0.006, rise: 0.04 })); add(out, at, sec, pulse(f, 0.5, 0.025, { rise: 0.04 })); },
  chime: (out, at, sec, f) => { add(out, at, sec + 0.5, triangle(f, 0.24, { decay: 2.2, rise: 0.002 })); add(out, at, 0.25, pulse(f * 2, 0.5, 0.045, { decay: 14, rise: 0.002 })); },
};
// Hits of one bar by sixteenth: [step, voice, seconds].
const BEATS = {
  boombap: () => [[0, kick(0.42), 0.3], [10, kick(0.32), 0.3], [4, noise(4200, 0.075, 22), 0.18], [12, noise(4200, 0.075, 22), 0.18],
    ...[0, 2, 4, 6, 8, 10, 12, 14].map((s) => [s, noise(20000, s % 4 ? 0.016 : 0.03, 90), 0.05])],
  bossa: () => [...[0, 6, 8, 14].map((s) => [s, kick(s % 8 ? 0.2 : 0.32), 0.3]),
    ...[0, 3, 6, 10, 12].map((s) => [s, pulse(1650, 0.5, 0.045, { decay: 90, rise: 0.001 }), 0.05]),
    ...Array.from({ length: 16 }, (_, s) => [s, noise(22000, s % 2 ? 0.01 : 0.02, 60), 0.06])],
  soft: () => [[0, kick(0.36), 0.3], [8, noise(3000, 0.05, 16), 0.22],
    ...[0, 2, 4, 6, 8, 10, 12, 14].map((s) => [s, noise(20000, s % 4 ? 0.009 : 0.018, 60), 0.07])],
};

// ---------------------------------------------------------------- one song
function render(song) {
  const beat = 60 / song.bpm, six = beat / 4;
  const bars = FORM.reduce((n, p) => n + p[1], 0);
  const n = Math.round((bars * 4 * beat + 2) * RATE);
  const music = new Float32Array(n), low = new Float32Array(n), drums = new Float32Array(n);
  // Swung: every second sixteenth of a pair of eighths comes late.
  const time = (bar, step) => bar * 4 * beat + step * six + (step % 4 === 2 ? six * song.swing * 2 : step % 2 ? six * song.swing : 0);
  let bar = 0;
  for (const [name, count] of FORM) {
    // The intro and outro play the first part's chords.
    const part = song.parts[name] || song.parts.a;
    for (let b = 0; b < count; b++, bar++) {
      const chord = chordOf(part.chords[b % part.chords.length]);
      const notes = voiced(chord);
      const soft = (at, m, sec, gain, decay) => add(music, at, sec, pulse(hz(m), 0.5, gain, { decay, rise: 0.012 }));
      if (song.comp === 'stab') {
        for (const [step, len] of [[0, 6], [10, 5]]) notes.forEach((m, i) => soft(time(bar, step) + i * 0.018, m, len * six, 0.042, 2.2));
      } else if (song.comp === 'strum') {
        for (const [step, len] of [[0, 5], [6, 3], [10, 5]]) notes.forEach((m, i) => soft(time(bar, step) + i * 0.016, m, len * six, 0.036, 4));
      } else {
        const run = [...notes, ...notes.slice(1, -1).reverse()];
        for (let k = 0; k < 8; k++) add(music, time(bar, k * 2), beat * 1.2, triangle(hz(run[k % run.length]), 0.085, { decay: 2.5 }));
      }
      // The bass: the root, then its fifth or the root again.
      const root = 36 + chord.root + (chord.root > 6 ? -12 : 0) + (chord.root < 2 ? 12 : 0);
      if (name === 'outro' || (name === 'intro' && b < 2)) {
        add(low, time(bar, 0), 3.8 * beat, triangle(hz(root), 0.2, { decay: 0.5 }));
      } else {
        add(low, time(bar, 0), 1.7 * beat, triangle(hz(root), 0.26, { decay: 0.9 }));
        add(low, time(bar, 10), 1.2 * beat, triangle(hz(root + (b % 2 ? 12 : 7)), 0.18, { decay: 0.9 }));
        for (const [step, voice, sec] of BEATS[song.beat]()) add(drums, time(bar, step), sec, voice);
      }
      // The tune; the outro holds the last chord's root and leaves room.
      if (name === 'intro') continue;
      if (name === 'outro') {
        if (b === 0) LEADS[song.lead](music, time(bar, 0), 3 * beat, hz(midi(song.parts.a.melody[0].split(' ').find((x) => /\d/.test(x)))));
        continue;
      }
      const line = part.melody[b].split(' ');
      for (let e = 0; e < 8; e++) {
        if (line[e] === '.' || line[e] === '-') continue;
        let len = 1;
        while (line[e + len] === '.') len++;
        LEADS[song.lead](music, time(bar, e * 2), len * 2 * six * 0.95, hz(midi(line[e])));
      }
    }
  }
  return mix(music, low, drums, beat);
}

// ---------------------------------------------------------------- the sound of the room
// A small, soft room: four damped combs and two allpasses.
function reverb(x, amount) {
  const out = new Float32Array(x.length);
  for (const [d, fb] of [[781, 0.84], [839, 0.83], [907, 0.82], [977, 0.81]]) {
    const line = new Float32Array(d);
    let k = 0, lp = 0;
    for (let i = 0; i < x.length; i++) { const y = line[k]; lp += 0.45 * (y - lp); line[k] = x[i] + lp * fb; k = (k + 1) % d; out[i] += y * 0.25; }
  }
  for (const d of [278, 112]) {
    const line = new Float32Array(d);
    let k = 0;
    for (let i = 0; i < x.length; i++) { const held = line[k], y = -out[i] * 0.5 + held; line[k] = out[i] + held * 0.5; out[i] = y; k = (k + 1) % d; }
  }
  return out.map((v) => v * amount);
}

function mix(music, low, drums, beat) {
  // Warmth: the sharp edges of the waves are filtered off.
  const a = 1 - Math.exp(-2 * Math.PI * 2800 / RATE), ad = 1 - Math.exp(-2 * Math.PI * 5000 / RATE);
  let m = 0, d = 0;
  for (let i = 0; i < music.length; i++) {
    m += a * (music[i] - m);
    d += ad * (drums[i] - d);
    // The tune and chords give way a little on each beat.
    music[i] = m * (1 - 0.12 * Math.max(0, Math.cos((((i / RATE) % beat) / beat) * Math.PI)));
    drums[i] = d;
  }
  const wet = reverb(music, 0.28);
  return music.map((v, i) => v + wet[i] + low[i] * 0.8 + drums[i] * 0.8);
}

// ---------------------------------------------------------------- the file
// As loud as the frog project's songs: quiet enough to sit under the game's sounds.
function wav(file, x) {
  let sq = 0, peak = 0;
  for (const v of x) { sq += v * v; peak = Math.max(peak, Math.abs(v)); }
  const k = Math.min(0.08 / Math.sqrt(sq / x.length), 0.7 / peak);
  const n = x.length, b = Buffer.alloc(44 + n * 2);
  b.write('RIFF', 0); b.writeUInt32LE(36 + n * 2, 4); b.write('WAVE', 8); b.write('fmt ', 12);
  b.writeUInt32LE(16, 16); b.writeUInt16LE(1, 20); b.writeUInt16LE(1, 22); b.writeUInt32LE(RATE, 24); b.writeUInt32LE(RATE * 2, 28);
  b.writeUInt16LE(2, 32); b.writeUInt16LE(16, 34); b.write('data', 36); b.writeUInt32LE(n * 2, 40);
  for (let i = 0; i < n; i++) b.writeInt16LE(Math.round(x[i] * k * Math.min(1, (n - i) / (RATE * 2.5)) * 32767), 44 + i * 2);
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
