// The dusk junkyard behind and under the game (spec 05 §8): a dithered sky with stars and a low sun, far
// junk heaps, a crane with a hanging magnet, power poles and wires, a fence; the dirt ground and the road.
// Every strip repeats seamlessly to the side, so the game can tile it as far as the world goes.
'use strict';
const { P, Canvas, bay } = require('./pixels');

const SKY = ['#262b44', '#3a4466', '#68386c', '#b55088', '#f6757a'];
const STAR = '#ead4aa';
const SUN = ['#feae34', '#fee761'];
const RIDGE = ['#3e2731', '#181425'];
const GROUND = ['#181425', '#3e2731', '#733e39', '#b86f50'];

// A small seeded random, so every run draws the same pictures.
function random(seed) { let s = seed; return () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; }
// A canvas whose x wraps around, so that whatever is drawn over its right edge comes back on the left.
class Strip extends Canvas {
  set(x, y, c) { super.set(((Math.round(x) % this.w) + this.w) % this.w, y, c); }
  get(x, y) { return super.get(((Math.round(x) % this.w) + this.w) % this.w, y); }
}
// The colour one step lighter, for halos and glints.
const SKY_UP = { '#262b44': '#3a4466', '#3a4466': '#5a6988', '#68386c': '#b55088', '#b55088': '#f6757a', '#f6757a': '#ead4aa' };
const lighter = (c) => SKY_UP[c] || P.up[c] || c;
// A wave that repeats exactly `n` times across the strip.
const wave = (x, w, n, phase = 0) => Math.sin((x / w) * Math.PI * 2 * n + phase);

// ---------------------------------------------------------------- the sky strip
// 960 wide, the horizon (where the world's ground starts) at the bottom row.
const SKY_W = 960, SKY_H = 320, BANDS = 230;
function skySheet() {
  const cv = new Strip(SKY_W, SKY_H), rnd = random(11);
  // Dithered bands: dark at the top, pink at the horizon.
  for (let y = 0; y < SKY_H; y++) {
    const f = Math.max(0, (y - (SKY_H - BANDS)) / BANDS) * (SKY.length - 1);
    for (let x = 0; x < SKY_W; x++) cv.set(x, y, SKY[Math.max(0, Math.min(SKY.length - 1, Math.floor(f + bay(x, y) - 0.5 + 0.5)))]);
  }
  for (let i = 0; i < 90; i++) {
    const y = Math.floor(rnd() ** 1.6 * (SKY_H - 130));
    cv.set(rnd() * SKY_W, y, STAR);
  }
  for (const [x, y] of [[120, 40], [470, 22], [700, 60], [880, 30]]) for (const [a, b] of [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]) cv.set(x + a, y + b, STAR);
  // The low sun with a dithered halo.
  const sx = 250, sy = SKY_H - 70, sr = 20;
  for (let y = sy - 46; y < sy + 46; y++) for (let x = sx - 46; x < sx + 46; x++) {
    const d = Math.hypot(x - sx, y - sy), c = cv.get(x, y);
    if (!c || y >= SKY_H) continue;
    if (d < sr) cv.set(x, y, SUN[1]);
    else if (d < sr + 2) cv.set(x, y, SUN[0]);
    else if (d < sr * 2.2 && bay(x, y) < (d < sr * 1.5 ? 0.5 : 0.25)) cv.set(x, y, lighter(c));
  }
  heaps(cv, rnd);
  return cv;
}

// Far heaps, the crane, near heaps with a fence, and power poles with sagging wires.
function heaps(cv, rnd) {
  const H = SKY_H, far = RIDGE[0], near = RIDGE[1];
  const farTop = (x) => H - 56 + 10 * wave(x, SKY_W, 3) + 8 * wave(x, SKY_W, 8, 2) + 4 * wave(x, SKY_W, 20);
  for (let x = 0; x < SKY_W; x++) for (let y = Math.round(farTop(x)); y < H; y++) cv.set(x, y, far);
  // Junk sticking out of the far heaps.
  for (let i = 0; i < 52; i++) {
    const x = Math.floor(rnd() * SKY_W), w = 2 + Math.floor(rnd() * 6), h = 2 + Math.floor(rnd() * 7), base = Math.round(farTop(x + w / 2));
    for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) if (!(yy === h - 1 && (xx === 0 || xx === w - 1))) cv.set(x + xx, base - yy, far);
  }
  crane(cv, 430, H - 120, far);
  crane(cv, 830, H - 100, far, true);
  // Near heaps, then a chain-link fence in front of them.
  const nearTop = (x) => H - 28 + 6 * wave(x, SKY_W, 6, 1) + 3 * wave(x, SKY_W, 26);
  for (let x = 0; x < SKY_W; x++) for (let y = Math.round(nearTop(x)); y < H; y++) cv.set(x, y, near);
  for (let i = 0; i < 60; i++) {
    const x = Math.floor(rnd() * SKY_W), w = 2 + Math.floor(rnd() * 5), h = 2 + Math.floor(rnd() * 5), base = Math.round(nearTop(x + w / 2));
    for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) cv.set(x + xx, base - yy, near);
  }
  for (let x = 0; x < SKY_W; x++) {
    if (x % 20 === 0) for (let y = H - 18; y < H; y++) cv.set(x, y, near);
    cv.set(x, H - 17, near);
    for (let y = H - 16; y < H; y++) if ((x + y) % 4 === 0 || (x - y + 4000) % 4 === 0) cv.set(x, y, near);
  }
  // Power poles every 160 pixels, wires sagging between them (and around the seam).
  const top = H - 86;
  for (let px = 60; px < SKY_W; px += 160) {
    for (let y = top; y < H - 20; y++) cv.set(px, y, near);
    for (let x = -5; x <= 5; x++) cv.set(px + x, top + 4, near);
    for (const off of [-5, 5]) for (let x = 0; x <= 160; x++) { const t = x / 160; cv.set(px + off + x, Math.round(top + 4 + 40 * t * (1 - t)), near); }
  }
}
// A tower crane: a lattice mast, a jib with a counterweight, and a magnet hanging on its cable.
function crane(cv, tx, jibY, c, flip = false) {
  const H = SKY_H, d = flip ? -1 : 1;
  for (let y = jibY; y < H - 40; y++) for (let x = 0; x < 5; x++) {
    const hole = x > 0 && x < 4 && (y + x) % 5 !== 0 && (y - x) % 5 !== 0;
    if (!hole) cv.set(tx + x, y, c);
  }
  for (let i = -70; i < 20; i++) { const x = tx + 2 + i * d; cv.set(x, jibY, c); cv.set(x, jibY + 1, c); if ((i & 3) === 0) cv.set(x, jibY + 2, c); cv.set(x, jibY + 4, c); }
  for (let i = -70; i < 20; i += 6) for (let k = 0; k < 3; k++) cv.set(tx + 2 + (i + k) * d, jibY + 2 + (k === 1 ? 0 : 1), c);
  for (let y = jibY - 8; y < jibY; y++) cv.set(tx + 2, y, c);
  for (let x = 12; x < 18; x++) for (let y = jibY + 3; y < jibY + 8; y++) cv.set(tx + 2 + x * d, y, c);
  const hx = tx + 2 - 48 * d;
  for (let y = jibY + 5; y < jibY + 30; y++) cv.set(hx, y, c);
  for (let x = -5; x <= 5; x++) for (let y = jibY + 30; y < jibY + 34; y++) cv.set(hx + x, y, c);
  for (const x of [-5, -4, 4, 5]) cv.set(hx + x, jibY + 34, c);
}

// A tile of stars on the darkest sky, for the sky above the strip.
function starsSheet() {
  const cv = new Strip(128, 128), rnd = random(5);
  for (let y = 0; y < 128; y++) for (let x = 0; x < 128; x++) cv.set(x, y, SKY[0]);
  for (let i = 0; i < 26; i++) cv.set(rnd() * 128, Math.floor(rnd() * 128), STAR);
  cv.set(40, 70, SUN[1]);
  return cv;
}

// ---------------------------------------------------------------- the ground and the road
// The dirt under the world: a lit top edge, darker further down, with pebbles, scrap and weeds.
const GROUND_W = 480, GROUND_H = 70;
function groundSheet() {
  const cv = new Strip(GROUND_W, GROUND_H), rnd = random(23);
  for (let y = 0; y < GROUND_H; y++) {
    const f = y / GROUND_H;
    for (let x = 0; x < GROUND_W; x++) {
      if (y === 0) { cv.set(x, y, GROUND[3]); continue; }
      const lv = Math.max(0, Math.min(2, Math.floor((1 - f) * 2.6 + bay(x, y) - 0.5)));
      cv.set(x, y, y < 3 ? GROUND[2] : GROUND[lv]);
    }
  }
  for (let i = 0; i < 70; i++) { const x = rnd() * GROUND_W, y = 3 + Math.floor(rnd() * 40); cv.set(x, y, GROUND[2]); cv.set(x + 1, y, GROUND[1]); }
  for (let i = 0; i < 40; i++) {
    const x = Math.floor(rnd() * GROUND_W), y = 4 + Math.floor(rnd() * 36);
    if (rnd() < 0.5) { cv.set(x, y, P.metal[2]); cv.set(x + 1, y, P.metal[0]); cv.set(x, y + 1, P.k); }
    else { cv.set(x, y, P.green[1]); cv.set(x + 1, y - 1, P.green[2]); cv.set(x - 1, y - 1, P.green[1]); }
  }
  // A puddle with the sunset in it.
  const px = 300, py = 30;
  for (let y = -3; y <= 3; y++) for (let x = -18; x <= 18; x++) {
    const v = (x / 18) ** 2 + (y / 3) ** 2;
    if (v <= 1) cv.set(px + x, py + y, Math.abs(x + 8) < 3 && y < 2 ? SUN[0] : y < 0 ? SKY[4] : bay(px + x, py + y) < 0.5 ? SKY[3] : SKY[4]);
    else if (v <= 1.25) cv.set(px + x, py + y, GROUND[0]);
  }
  for (let x = -12; x <= 12; x += 6) cv.set(px + x, py - 1, P.eyeW);
  return cv;
}
// The road from the base to the mountain: trodden dirt with two tyre tracks.
const ROAD_W = 480, ROAD_H = 14;
function roadSheet() {
  const cv = new Strip(ROAD_W, ROAD_H), rnd = random(31);
  for (let y = 0; y < ROAD_H; y++) for (let x = 0; x < ROAD_W; x++) cv.set(x, y, GROUND[2]);
  // Worn lighter in the middle, two dark tyre tracks.
  for (let y = 5; y <= 8; y++) for (let x = 0; x < ROAD_W; x++) if (bay(x, y) < 0.25) cv.set(x, y, GROUND[3]);
  for (const ty of [3, 10]) for (let x = 0; x < ROAD_W; x++) { cv.set(x, ty, GROUND[1]); if ((x >> 1) % 3) cv.set(x, ty + 1, GROUND[1]); }
  for (let i = 0; i < 24; i++) { const x = rnd() * ROAD_W, y = 1 + Math.floor(rnd() * (ROAD_H - 2)); cv.set(x, y, GROUND[3]); cv.set(x + 1, y, GROUND[1]); }
  return cv;
}

module.exports = { sheets: { sky: skySheet, stars: starsSheet, ground: groundSheet, road: roadSheet } };
