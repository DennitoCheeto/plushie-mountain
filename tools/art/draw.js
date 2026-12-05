// Draws every pixel-art sprite sheet of the game (spec 05, §10) pixel by pixel and writes them as PNGs
// into src/art/. Every pixel is one of the 32 colours of Endesga 32; effects are dithered, never blended.
//
//   node tools/art/draw.js            draws every sheet
//   node tools/art/draw.js raccoons   draws only the sheets whose name starts with "raccoons"
//
// A sheet touched up by hand in Pixelorama is listed in tools/art/hand-edited.txt; this tool then
// leaves it alone. Sheet layouts (cell sizes, rows, columns) are mirrored in src/art/pixel_art.gd.
'use strict';
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..', '..');
const OUT = path.join(ROOT, 'src', 'art');
const HAND_EDITED = path.join(__dirname, 'hand-edited.txt');

const { P, Canvas, bay, sprite, rot, disc, beam, ell, tri, recolour, png } = require('./pixels');

// ---------------------------------------------------------------- tools and things
const MALLET = ['kkkkkkk', 'kDDDDCk', 'kDCCCBk', 'kCBBBAk', 'kkkrkkk', '...kr..', '...kr..', '...kr..', '...kr..', '...kk..'];
const HAMMER = ['kkkkk..', 'kDCCBk.', 'kBkkkk.', '..kr...', '..ks...', '..ks...', '..kk...'];

// ---------------------------------------------------------------- raccoons
// The head, facing the player (turned a little towards dir). Returns the top of the head.
function head(cv, hx, hy, s, dir, fur, o = {}) {
  const u = s * 1.2;
  tri(cv, [hx - 6.2 * u, hy - 1.5 * u], [hx - 1.8 * u, hy - 4.6 * u], [hx - 5.6 * u, hy - 9 * u], fur[2], fur[0]);
  tri(cv, [hx + 6.2 * u, hy - 1.5 * u], [hx + 1.8 * u, hy - 4.6 * u], [hx + 5.6 * u, hy - 9 * u], fur[2], fur[0]);
  const inH = ell(cv, fur, hx, hy, 6.8 * u, 5.5 * u);
  const fcx = hx + dir * 0.8 * u;
  for (let y = Math.floor(hy - 6 * u); y <= hy + 6 * u; y++) for (let x = Math.floor(hx - 7 * u); x <= hx + 7 * u; x++) {
    if (!inH(x, y) || cv.get(x, y) === P.k) continue;
    const fx = (x - fcx) / u, fy = (y - hy) / u;
    if (fy > -3.9 && fy < -2.3 && Math.abs(fx) < 4.4) cv.set(x, y, fur[3]);
    if (Math.abs(fx) < 0.7 && fy < -1.4) cv.set(x, y, fur[1]);
    for (const e of [-1, 1]) if (((fx - e * 2.7) / 2.5) ** 2 + ((fy + 0.6) / 1.9) ** 2 <= 1) cv.set(x, y, fur[0]);
    for (const e of [-1, 1]) if (((fx - e * 4.4) / 2.2) ** 2 + ((fy - 2.6) / 1.7) ** 2 <= 1) cv.set(x, y, fur[3]);
    if ((fx / 3) ** 2 + ((fy - 2.7) / 2.1) ** 2 <= 1) cv.set(x, y, fx < 0.5 && fy < 3 ? P.eyeW : fur[3]);
  }
  for (const e of [-1, 1]) {
    const ex = Math.round(fcx + e * 2.7 * u - 0.5), ey = Math.round(hy - 1.6 * u);
    const back = dir > 0 ? ex : ex + 1, front = dir > 0 ? ex + 1 : ex;
    if (o.blink) {
      // Closed eyes: a dark line inside the mask.
      cv.set(back, ey + 1, P.k); cv.set(front, ey + 1, P.k);
      continue;
    }
    cv.set(back, ey, P.eyeW); cv.set(front, ey, P.eyeW);
    cv.set(back, ey + 1, P.eyeW); cv.set(front, ey + 1, P.pupil);
    cv.set(back, ey + 2, P.eyeW); cv.set(front, ey + 2, P.pupil);
  }
  const nx = Math.round(fcx), ny = Math.round(hy + 1.2 * u);
  for (const [x, y] of [[-1, 0], [0, 0], [1, 0], [0, 1]]) cv.set(nx + x, ny + y, P.k);
  cv.set(nx, ny - 1, P.k); cv.set(nx + 1, ny - 1, P.k); cv.set(nx - 1, ny - 1, P.metal[2]);
  cv.set(nx - 1, ny + 2, P.k); cv.set(nx + 1, ny + 2, P.k);
  for (const e of [-1, 1]) cv.set(Math.round(fcx + e * 4.6 * u), Math.round(hy + 1.2 * u), P.blush);
  return hy - 5.5 * u;
}
function paw(cv, fur, x, y, s) { ell(cv, [P.k, fur[0], fur[1], fur[1]], x, y, 1.4 * Math.max(1, s * 0.8), 1.2 * Math.max(1, s * 0.8)); }
function arm(cv, fur, x0, y0, x1, y1, s) { beam(cv, x0, y0, x1, y1, Math.max(2, Math.round(1.8 * s)), [fur[1], fur[2]]); paw(cv, fur, x1, y1, s); }
function helmet(cv, cx, top, rx, ramp) {
  const hr = Math.round(rx * 0.9), hv = Math.max(3, Math.round(rx * 0.6)), hy = top + Math.round(hv * 0.6);
  for (let y = hy - hv - 1; y <= hy; y++) for (let x = cx - hr - 2; x <= cx + hr + 2; x++) {
    const v = ((x - cx) / hr) ** 2 + ((y - hy) / hv) ** 2;
    if (v <= 1) {
      const lv = Math.max(0, Math.min(3, Math.floor(((-(x - cx) / hr) * 0.6 + (-(y - hy) / hv) * 0.7 + 0.5) * 2.4 + bay(x, y) * 0.6)));
      cv.set(x, y, ramp[lv]);
    } else if (((x - cx) / (hr + 1)) ** 2 + ((y - hy) / (hv + 1)) ** 2 <= 1) cv.set(x, y, P.k);
  }
  const bw = Math.round(rx * 1.15);
  for (let x = cx - bw; x <= cx + bw; x++) { cv.set(x, hy + 1, P.k); cv.set(x, hy + 2, x < cx ? ramp[2] : ramp[1]); cv.set(x, hy + 3, P.k); }
  cv.set(cx - bw - 1, hy + 2, P.k); cv.set(cx + bw + 1, hy + 2, P.k);
  cv.set(cx - Math.round(hr * 0.5), hy - hv + 2, ramp[3]);
}

// A raccoon worker standing on `bottom`. o: gear (ramp), pose ('carry' | 'tool' | 'raise' | 'up' | 'down'),
// step, bob, blink, sx/sy (squash), reach, pull.
function raccoon(cv, cx, bottom, o = {}) {
  const s = 1, dir = 1, fur = P.metal, bob = o.bob || 0, step = o.step || 0;
  // The ringed tail.
  const p0 = [cx - dir * 3 * s, bottom - 4 * s], c = [cx - dir * 13 * s, bottom - 2 * s + (o.tail || 0)], p1 = [cx - dir * 10 * s, bottom - 14 * s + (o.tail || 0)];
  const at = (t) => [0, 1].map((i) => (1 - t) ** 2 * p0[i] + 2 * (1 - t) * t * c[i] + t * t * p1[i]);
  for (const pass of [0, 1]) for (let i = 0; i <= 80; i++) {
    const t = i / 80, [x, y] = at(t), r = (2.6 - 0.9 * t) * s + (pass ? 0 : 1);
    for (let yy = -Math.ceil(r); yy <= r; yy++) for (let xx = -Math.ceil(r); xx <= r; xx++) {
      if (xx * xx + yy * yy > r * r + 0.3) continue;
      if (!pass) { cv.set(x + xx, y + yy, P.k); continue; }
      const dark = Math.floor(t * 6) % 2 === 1 || t > 0.9;
      cv.set(x + xx, y + yy, dark ? (yy < -r * 0.3 ? fur[1] : fur[0]) : (yy < -r * 0.3 ? fur[3] : fur[2]));
    }
  }
  // Feet and body.
  const pawR = [P.k, fur[0], fur[1], fur[1]];
  ell(cv, pawR, cx - 2.2 * s + step, bottom - 0.6 * s, 2 * s, 1.2 * s);
  ell(cv, pawR, cx + 2.4 * s - step, bottom - 0.6 * s, 2 * s, 1.2 * s);
  const bcy = bottom - 5.6 * s + bob, inB = ell(cv, fur, cx, bcy, 4.8 * s * (o.sx || 1), 5.4 * s * (o.sy || 1));
  const box = [cx - 6 * s, bcy - 6 * s, cx + 6 * s, bottom];
  if (o.gear) {
    recolour(cv, ...box, (x, y) => inB(x, y) && y >= bcy - 1.4 * s, fur, o.gear.slice(0, 3));
    for (const sx of [-2, 2]) for (let y = bcy - 5 * s; y < bcy - 2.6 * s; y++) if (inB(cx + sx * s, y)) cv.set(cx + sx * s, y, o.gear[1]);
  }
  const sw = o.sx || 1, sh = [cx + dir * 2.5 * s * sw, bcy - 3 * s * (o.sy || 1)], shB = [cx - dir * 3 * s * sw, bcy - 3 * s * (o.sy || 1)];
  const hx = cx + dir * 1.2 * s, hy = bottom - 15.5 * s + bob;
  let hand = null;
  if (o.pose === 'up') {
    const hl = [hx - 7.6 * s, hy - 7 * s], hr = [hx + 7.6 * s, hy - 7 * s];
    arm(cv, fur, ...shB, ...hl, s); arm(cv, fur, ...sh, ...hr, s);
  }
  const top = head(cv, Math.round(hx), Math.round(hy), s, dir, fur, o);
  if (o.pose === 'carry') {
    const bx = cx + dir * 4 * s, by = bcy - 0.5 * s;
    paw(cv, fur, bx - 4.5 * s, by, s); paw(cv, fur, bx + 4.5 * s, by, s);
  } else if (o.pose === 'tool') {
    hand = [cx + dir * 7 * s + (o.pull || 0), bcy - 1 * s + (o.reach || 0)];
    arm(cv, fur, ...sh, ...hand, s);
  } else if (o.pose === 'raise') {
    hand = [cx + dir * 6 * s, bcy - 9 * s];
    arm(cv, fur, ...sh, ...hand, s);
  } else if (o.pose !== 'up') arm(cv, fur, ...sh, cx + dir * 4.5 * s, bcy + 1.5 * s, s);
  return { hx: Math.round(hx), hy: Math.round(hy), top, hand };
}

// Walk cycle: feet apart, together, apart the other way, together; the body bobs on the together frames.
const STEP = [2, 0, -2, 0];
const BOB = [0, -1, 0, -1];

// The four raccoon kinds and how each wears its gear and holds its tool.
const KINDS = {
  hauler: {
    gear: P.orange,
    dress() {},
    hold(cv, r) {},
  },
  smasher: {
    gear: P.teal,
    dress(cv, r) { helmet(cv, r.hx, Math.round(r.top - 2), 6, P.yellow); },
    hold(cv, r, swing) {
      if (!r.hand) return;
      if (swing === 'up') sprite(cv, MALLET, r.hand[0] - 3, r.hand[1] - 9);
      else sprite(cv, rot(MALLET, 1), r.hand[0] - 1, r.hand[1] - 4);
    },
  },
  builder: {
    gear: P.pink,
    dress(cv, r) {
      // A hot-pink bandana with its knot flying out behind.
      const by = Math.round(r.hy - 3.2);
      for (let x = -6; x <= 5; x++) { const c = cv.get(r.hx + x, by); if (c && c !== P.k) { cv.set(r.hx + x, by, P.pink[1]); cv.set(r.hx + x, by - 1, x < 0 ? P.pink[2] : P.pink[1]); } }
      for (const [x, y] of [[-7, 0], [-8, 1], [-9, 0], [-8, 2], [-9, 3]]) cv.set(r.hx + x, by + y, P.pink[1]);
    },
    hold(cv, r, swing) {
      if (!r.hand) return;
      if (swing === 'up') sprite(cv, HAMMER, r.hand[0] - 2, r.hand[1] - 6);
      else sprite(cv, rot(HAMMER, 1), r.hand[0] - 1, r.hand[1] - 3);
    },
  },
  daredevil: {
    gear: P.red,
    dress(cv, r) {
      // Blue goggles on a strap.
      const gy = Math.round(r.hy - 3);
      for (let x = -5; x <= 5; x++) cv.set(r.hx + x, gy, P.k);
      for (const gx of [r.hx - 1, r.hx + 3]) { disc(cv, gx, gy, 2, P.k); disc(cv, gx, gy, 1, P.blue[1]); cv.set(gx - 1, gy - 1, P.blue[2]); }
    },
    hold() {},
  },
};

// Raccoon sheet: a 32x32 cell per frame; for each kind four rows (walk, work, idle, carry) of up to 4 frames.
// The feet stand at (RACCOON_FOOT) in every cell.
const RACCOON_CELL = 32;
const RACCOON_FOOT = [15, 29];
const ANIMS = ['walk', 'work', 'idle', 'carry'];

function raccoonFrame(kind, anim, f) {
  const k = KINDS[kind], cv = new Canvas(RACCOON_CELL, RACCOON_CELL);
  const [cx, bottom] = RACCOON_FOOT;
  let o = { gear: k.gear }, swing = 'down';
  if (anim === 'walk' || (anim === 'carry' && kind !== 'hauler')) {
    o = { ...o, step: STEP[f], bob: BOB[f], tail: BOB[f], pose: kind === 'hauler' || kind === 'daredevil' ? 'down' : 'tool', reach: 2 };
  } else if (anim === 'carry') {
    // Carrying in front of the body; the thing itself is drawn by the game on top.
    o = { ...o, step: STEP[f], bob: BOB[f], tail: BOB[f], pose: 'carry', sy: f % 2 ? 1.04 : 0.96 };
  } else if (anim === 'work') {
    // Wind up, hit, rest. A hauler tips its load into the press; the daredevil spreads its arms.
    if (kind === 'hauler' || kind === 'daredevil') o = { ...o, pose: f === 1 ? 'up' : 'raise', bob: f === 1 ? -1 : 0 };
    else if (f === 0) { o = { ...o, pose: 'raise', sx: 1.05, sy: 0.95 }; swing = 'up'; }
    else if (f === 1) o = { ...o, pose: 'tool', reach: 2, pull: 2, sy: 0.94, sx: 1.06 };
    else o = { ...o, pose: 'tool' };
  } else {
    // Idle: eyes open, then a blink.
    o = { ...o, pose: kind === 'hauler' || kind === 'daredevil' ? 'down' : 'tool', blink: f === 1 };
  }
  const r = raccoon(cv, cx, bottom, o);
  k.dress(cv, r);
  k.hold(cv, r, swing);
  return cv;
}
// How many frames each animation has (the rest of its row stays empty).
const FRAMES = { walk: 4, work: 3, idle: 2, carry: 4 };

function raccoonSheet() {
  const kinds = Object.keys(KINDS);
  const cv = new Canvas(RACCOON_CELL * 4, RACCOON_CELL * kinds.length * ANIMS.length);
  kinds.forEach((kind, ki) => ANIMS.forEach((anim, ai) => {
    for (let f = 0; f < FRAMES[anim]; f++) cv.paste(raccoonFrame(kind, anim, f), f * RACCOON_CELL, (ki * ANIMS.length + ai) * RACCOON_CELL);
  }));
  return cv;
}

// ---------------------------------------------------------------- every sheet
const SHEETS = { raccoons: raccoonSheet, ...require('./things').sheets, ...require('./scenery').sheets };

const handEdited = fs.existsSync(HAND_EDITED)
  ? fs.readFileSync(HAND_EDITED, 'utf8').split('\n').map((l) => l.trim()).filter((l) => l && !l.startsWith('#'))
  : [];
for (const [name, draw] of Object.entries(SHEETS)) {
  if (process.argv[2] && !name.startsWith(process.argv[2])) continue;
  if (handEdited.includes(name)) { console.log(`${name}: hand-edited, left alone`); continue; }
  const cv = draw();
  png(path.join(OUT, `${name}.png`), cv);
  console.log(`${name}: ${cv.w}x${cv.h}`);
}
