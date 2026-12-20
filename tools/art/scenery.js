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

// ---------------------------------------------------------------- the sky
// Everything in the sky that repeats to the side must not look repeated (spec 08 §7): the bands are the
// same all the way along, the stars are a wide tile, the sun is a picture of its own that the game draws
// once, and the heaps are as wide as a 4K screen.
const SKY_H = 320, BANDS = 230;
// The dithered bands, dark at the top, pink at the horizon (the bottom row). They repeat every 4 pixels.
function band(x, y) {
  const f = Math.max(0, (y - (SKY_H - BANDS)) / BANDS) * (SKY.length - 1);
  return SKY[Math.max(0, Math.min(SKY.length - 1, Math.floor(f + bay(x, y))))];
}
function skySheet() {
  const cv = new Strip(16, SKY_H);
  for (let y = 0; y < SKY_H; y++) for (let x = 0; x < cv.w; x++) cv.set(x, y, band(x, y));
  return cv;
}
// The low sun with a dithered halo; its bottom row lies SUN_ABOVE rows over the horizon. The halo
// lightens the bands behind it, so the game puts it on a multiple of 4 pixels.
const SUN_SIZE = 92, SUN_ABOVE = 24;
function sunSheet() {
  const cv = new Canvas(SUN_SIZE, SUN_SIZE), r = 20, mid = SUN_SIZE / 2, top = SKY_H - SUN_ABOVE - SUN_SIZE;
  for (let y = 0; y < SUN_SIZE; y++) for (let x = 0; x < SUN_SIZE; x++) {
    const d = Math.hypot(x - mid, y - mid);
    if (d < r) cv.set(x, y, SUN[1]);
    else if (d < r + 2) cv.set(x, y, SUN[0]);
    else if (d < r * 2.2 && bay(x, y + top) < (d < r * 1.5 ? 0.5 : 0.25)) cv.set(x, y, lighter(band(x, y + top)));
  }
  return cv;
}

const HEAPS_W = 3840, HEAPS_H = 150;
// Far heaps, cranes, near heaps with a fence, and power poles with sagging wires; the horizon is the
// bottom row and nothing is drawn over the sky between them.
function heapsSheet() {
  const cv = new Strip(HEAPS_W, HEAPS_H), rnd = random(11), W = HEAPS_W, H = HEAPS_H;
  const far = RIDGE[0], near = RIDGE[1];
  const farTop = (x) => H - 56 + 8 * wave(x, W, 11) + 5 * wave(x, W, 7, 1) + 7 * wave(x, W, 31, 2) + 4 * wave(x, W, 83);
  for (let x = 0; x < W; x++) for (let y = Math.round(farTop(x)); y < H; y++) cv.set(x, y, far);
  // Junk sticking out of the far heaps.
  for (let i = 0; i < 208; i++) {
    const x = Math.floor(rnd() * W), w = 2 + Math.floor(rnd() * 6), h = 2 + Math.floor(rnd() * 7), base = Math.round(farTop(x + w / 2));
    for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) if (!(yy === h - 1 && (xx === 0 || xx === w - 1))) cv.set(x + xx, base - yy, far);
  }
  for (const [x, up, flip] of [[430, 120, false], [1230, 100, true], [1390, 126, false], [2290, 108, false], [3170, 118, true]]) crane(cv, x, H - up, far, flip);
  // Near heaps, then a chain-link fence in front of them.
  const nearTop = (x) => H - 28 + 5 * wave(x, W, 23, 1) + 3 * wave(x, W, 14) + 3 * wave(x, W, 105);
  for (let x = 0; x < W; x++) for (let y = Math.round(nearTop(x)); y < H; y++) cv.set(x, y, near);
  for (let i = 0; i < 240; i++) {
    const x = Math.floor(rnd() * W), w = 2 + Math.floor(rnd() * 5), h = 2 + Math.floor(rnd() * 5), base = Math.round(nearTop(x + w / 2));
    for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) cv.set(x + xx, base - yy, near);
  }
  for (let x = 0; x < W; x++) {
    if (x % 20 === 0) for (let y = H - 18; y < H; y++) cv.set(x, y, near);
    cv.set(x, H - 17, near);
    for (let y = H - 16; y < H; y++) if ((x + y) % 4 === 0 || (x - y + 4000) % 4 === 0) cv.set(x, y, near);
  }
  // Power poles every 160 pixels, wires sagging between them (and around the seam).
  const top = H - 86;
  for (let px = 60; px < W; px += 160) {
    for (let y = top; y < H - 20; y++) cv.set(px, y, near);
    for (let x = -5; x <= 5; x++) cv.set(px + x, top + 4, near);
    for (const off of [-5, 5]) for (let x = 0; x <= 160; x++) { const t = x / 160; cv.set(px + off + x, Math.round(top + 4 + 40 * t * (1 - t)), near); }
  }
  return cv;
}
// A tower crane: a lattice mast, a jib with a counterweight, and a magnet hanging on its cable.
function crane(cv, tx, jibY, c, flip = false) {
  const H = HEAPS_H, d = flip ? -1 : 1;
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

// The stars, on nothing (the sky's bands lie behind): a wide tile, thinner towards its bottom, which
// the game puts a little above the pink.
const STARS_W = 960, STARS_H = 540;
function starsSheet() {
  const cv = new Strip(STARS_W, STARS_H), rnd = random(5);
  for (let i = 0; i < 620; i++) {
    const x = rnd() * STARS_W, y = Math.floor(rnd() * STARS_H);
    if (rnd() < (STARS_H - y) / 200) cv.set(x, y, STAR);
  }
  for (const [x, y] of [[120, 340], [410, 150], [640, 420], [880, 250], [270, 60]]) {
    for (const [a, b] of [[0, 0], [1, 0], [-1, 0], [0, 1], [0, -1]]) cv.set(x + a, y + b, STAR);
  }
  return cv;
}

// ---------------------------------------------------------------- the ground and the road
// The packed earth under the world (spec 08b §6, choice A): strips of `GROUND_H` rows under each other,
// each repeating to the side. The first has the surface: a lit edge and weeds. The others are the
// earth further down, each darker than the one before, with stones pressed into it; the game puts them
// under each other as deep as the world goes, so no stone may cross the edge of its strip.
const GROUND_W = 480, GROUND_H = 80;
// How bright a strip is at its top and bottom: 2 is GROUND[2], 1 is GROUND[1], 0 is GROUND[0].
const EARTH = [[2.0, 1.2], [1.2, 1.0], [1.0, 1.0], [0.94, 0.94], [0.82, 0.82]];
function groundSheet() {
  const sheet = new Canvas(GROUND_W, GROUND_H * EARTH.length);
  EARTH.forEach(([top, bottom], i) => sheet.paste(earth(i, top, bottom), 0, i * GROUND_H));
  return sheet;
}
function earth(strip, top, bottom) {
  const cv = new Strip(GROUND_W, GROUND_H), rnd = random(23 + strip * 7), m = P.metal;
  for (let y = 0; y < GROUND_H; y++) {
    const lv = top + (bottom - top) * Math.min(1, y / 72);
    for (let x = 0; x < GROUND_W; x++) cv.set(x, y, GROUND[Math.max(0, Math.min(2, Math.floor(lv + bay(x, y))))]);
  }
  // Crumbs: a lighter pixel over a darker one.
  for (let i = 0; i < 90; i++) {
    const x = Math.floor(rnd() * GROUND_W), y = 4 + Math.floor(rnd() * (GROUND_H - 7)), w = 1 + Math.floor(rnd() * 3);
    for (let j = 0; j < w; j++) { cv.set(x + j, y, strip < 3 ? GROUND[2] : GROUND[1]); cv.set(x + j, y + 1, GROUND[0]); }
  }
  // Stones, lit from the top left, duller further down.
  const stone = strip < 2 ? [m[0], m[1], m[2]] : strip < 4 ? [P.ui[1], m[0], m[1]] : [P.ui[1], m[0], m[0]];
  for (let i = 0; i < 15; i++) {
    const rx = 2 + rnd() * rnd() * 7, ry = Math.max(1.5, rx * (0.5 + rnd() * 0.25));
    const cx = Math.floor(i * GROUND_W / 15 + rnd() * 22), cy = Math.round(ry + 9 + rnd() * (GROUND_H - 2 * ry - 13));
    const reach = Math.ceil(rx) + 1;
    for (let y = -reach; y <= reach; y++) for (let x = -reach; x <= reach; x++) {
      const d = (x / rx) ** 2 + (y / ry) ** 2;
      if (d <= 1) cv.set(cx + x, cy + y, (x / rx) + (y / ry) < -0.6 ? stone[2] : (x / rx) + (y / ry) > 0.7 ? stone[0] : stone[1]);
      else if (y > 0 && (x / (rx + 1)) ** 2 + (y / (ry + 1)) ** 2 <= 1) cv.set(cx + x, cy + y, GROUND[0]);
    }
  }
  if (strip > 0) return cv;
  // The lit edge at the top, and weeds on it.
  for (let x = 0; x < GROUND_W; x++) { cv.set(x, 0, GROUND[3]); cv.set(x, 1, GROUND[2]); cv.set(x, 2, GROUND[2]); }
  for (let i = 0; i < 26; i++) {
    const x = Math.floor(rnd() * GROUND_W), y = 3 + Math.floor(rnd() * 3);
    cv.set(x, y, P.green[1]); cv.set(x + 1, y - 1, P.green[2]); cv.set(x - 1, y - 1, P.green[1]);
  }
  return cv;
}
// The road from the base to the mountain, a strip per road level under each other (spec 08 §7):
// trodden dirt with two tyre tracks, gravel, and paved with a dashed line down the middle.
const ROAD_W = 480, ROAD_H = 14;
function roadSheet() {
  const cv = new Canvas(ROAD_W, ROAD_H * 3);
  [dirtRoad(), gravelRoad(), pavedRoad()].forEach((road, i) => cv.paste(road, 0, i * ROAD_H));
  return cv;
}
function dirtRoad() {
  const cv = new Strip(ROAD_W, ROAD_H), rnd = random(31);
  for (let y = 0; y < ROAD_H; y++) for (let x = 0; x < ROAD_W; x++) cv.set(x, y, GROUND[2]);
  // Worn lighter in the middle, two dark tyre tracks.
  for (let y = 5; y <= 8; y++) for (let x = 0; x < ROAD_W; x++) if (bay(x, y) < 0.25) cv.set(x, y, GROUND[3]);
  for (const ty of [3, 10]) for (let x = 0; x < ROAD_W; x++) { cv.set(x, ty, GROUND[1]); if ((x >> 1) % 3) cv.set(x, ty + 1, GROUND[1]); }
  for (let i = 0; i < 24; i++) { const x = rnd() * ROAD_W, y = 1 + Math.floor(rnd() * (ROAD_H - 2)); cv.set(x, y, GROUND[3]); cv.set(x + 1, y, GROUND[1]); }
  return cv;
}
// Grey and sandy stones, packed, with an edge of bigger ones and two worn tracks.
function gravelRoad() {
  const cv = new Strip(ROAD_W, ROAD_H), rnd = random(47), m = P.metal;
  for (let y = 0; y < ROAD_H; y++) for (let x = 0; x < ROAD_W; x++) cv.set(x, y, m[1]);
  for (let i = 0; i < 1500; i++) {
    const x = Math.floor(rnd() * ROAD_W), y = Math.floor(rnd() * ROAD_H), kind = rnd();
    const c = kind < 0.45 ? m[2] : kind < 0.6 ? P.wood[2] : m[0];
    cv.set(x, y, c);
    if (kind < 0.3) cv.set(x + 1, y, c);
  }
  for (const ty of [4, 10]) for (let x = 0; x < ROAD_W; x++) if (bay(x, ty) < 0.7) cv.set(x, ty, m[0]);
  for (const ty of [0, ROAD_H - 1]) for (let x = 0; x < ROAD_W; x += 4) {
    const c = rnd() < 0.5 ? m[2] : m[3];
    for (let i = 0; i < 3; i++) cv.set(x + i, ty, c);
    cv.set(x + 3, ty, m[0]);
  }
  return cv;
}
// Flattened junk rolled into dark asphalt: light kerbs, a yellow dashed line, a patch here and there.
function pavedRoad() {
  const cv = new Strip(ROAD_W, ROAD_H), rnd = random(59), m = P.metal;
  for (let y = 0; y < ROAD_H; y++) for (let x = 0; x < ROAD_W; x++) cv.set(x, y, y === 0 || y === ROAD_H - 1 ? m[2] : m[0]);
  for (let x = 0; x < ROAD_W; x++) { cv.set(x, 1, P.k); cv.set(x, ROAD_H - 1, m[1]); }
  for (let x = 0; x < ROAD_W; x += 12) { cv.set(x, 0, m[1]); cv.set(x, ROAD_H - 1, P.k); }
  for (let i = 0; i < 70; i++) cv.set(rnd() * ROAD_W, 2 + Math.floor(rnd() * 10), rnd() < 0.6 ? m[1] : P.ui[1]);
  for (const px of [90, 310]) for (let y = 9; y < 12; y++) for (let x = 0; x < 16; x++) cv.set(px + x, y, P.ui[1]);
  for (let x = 0; x < ROAD_W; x += 24) for (let i = 0; i < 14; i++) for (const y of [6, 7]) cv.set(x + i, y, y === 6 ? P.yellow[3] : P.yellow[2]);
  return cv;
}

module.exports = { sheets: { sky: skySheet, sun: sunSheet, heaps: heapsSheet, stars: starsSheet, ground: groundSheet, road: roadSheet } };
