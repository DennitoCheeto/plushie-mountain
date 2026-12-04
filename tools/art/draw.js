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
const zlib = require('zlib');
const path = require('path');

const ROOT = path.join(__dirname, '..', '..');
const OUT = path.join(ROOT, 'src', 'art');
const HAND_EDITED = path.join(__dirname, 'hand-edited.txt');

// ---------------------------------------------------------------- palette: Endesga 32 (Lospec)
const ENDESGA_32 = [
  '#be4a2f', '#d77643', '#ead4aa', '#e4a672', '#b86f50', '#733e39', '#3e2731', '#a22633',
  '#e43b44', '#f77622', '#feae34', '#fee761', '#63c74d', '#3e8948', '#265c42', '#193c3e',
  '#124e89', '#0099db', '#2ce8f5', '#ffffff', '#c0cbdc', '#8b9bb4', '#5a6988', '#3a4466',
  '#262b44', '#181425', '#ff0044', '#68386c', '#b55088', '#e8b796', '#f6757a', '#c28569',
];

// Roles of the dusk junkyard look; every ramp goes dark -> light.
const P = (() => {
  const def = {
    k: '#181425', eyeW: '#ffffff', pupil: '#181425', blush: '#f6757a', mouth: '#3e2731', deep: '#181425',
    wood: ['#3e2731', '#733e39', '#b86f50', '#e4a672'], metal: ['#3a4466', '#5a6988', '#8b9bb4', '#c0cbdc'],
    yellow: ['#733e39', '#f77622', '#feae34', '#fee761'], red: ['#3e2731', '#a22633', '#e43b44', '#f6757a'],
    blue: ['#124e89', '#0099db', '#2ce8f5'], green: ['#193c3e', '#265c42', '#3e8948', '#63c74d'],
    orange: ['#be4a2f', '#f77622', '#feae34', '#ead4aa'], pink: ['#68386c', '#ff0044', '#f6757a', '#ead4aa'],
    purple: ['#262b44', '#68386c', '#b55088', '#e8b796'], teal: ['#124e89', '#0099db', '#2ce8f5', '#ffffff'],
    gem: ['#b55088', '#f6757a', '#ffffff'], ui: ['#181425', '#262b44', '#3a4466', '#5a6988'],
  };
  const ramps = ['wood', 'metal', 'yellow', 'red', 'blue', 'green', 'orange', 'pink', 'purple', 'teal', 'gem'];
  const code = { k: def.k, w: def.eyeW, p: def.pupil, '!': def.blush, n: def.mouth };
  const put = (chars, ramp) => [...chars].forEach((ch, i) => { code[ch] = ramp[i]; });
  put('qrst', def.wood); put('ABCD', def.metal); put('EFGH', def.yellow); put('IJKL', def.red);
  put('MNO', def.blue); put('PQRS', def.green); put('TUVX', def.orange); put('YZyz', def.pink);
  put('1234', def.purple); put('5678', def.teal); put('ghi', def.gem);
  // The darker and lighter neighbour of each colour inside its ramp (the first ramp wins).
  const down = {}, up = {};
  for (const r of [...ramps.map((n) => def[n]), def.ui]) r.forEach((c, i) => {
    if (!(c in down)) down[c] = i > 0 ? r[i - 1] : def.deep;
    if (!(c in up)) up[c] = i < r.length - 1 ? r[i + 1] : c;
  });
  down[def.k] = def.k; up[def.k] = def.k;
  return { ...def, code, down, up };
})();

// ---------------------------------------------------------------- canvas and helpers
class Canvas {
  constructor(w, h) { this.w = w; this.h = h; this.px = new Array(w * h).fill(null); }
  set(x, y, c) { x = Math.round(x); y = Math.round(y); if (c && x >= 0 && y >= 0 && x < this.w && y < this.h) this.px[y * this.w + x] = c; }
  get(x, y) { x = Math.round(x); y = Math.round(y); return x >= 0 && y >= 0 && x < this.w && y < this.h ? this.px[y * this.w + x] : null; }
  // Pastes another canvas at (x0, y0); `shade` steps every colour darker (< 0) or lighter (> 0).
  paste(other, x0, y0, shade = 0) {
    for (let y = 0; y < other.h; y++) for (let x = 0; x < other.w; x++) {
      let c = other.px[y * other.w + x];
      for (let i = 0; i < Math.abs(shade); i++) c = c && (shade < 0 ? P.down[c] : P.up[c]) || c;
      this.set(x0 + x, y0 + y, c);
    }
  }
}
const BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]];
const bay = (x, y) => (BAYER[((y % 4) + 4) % 4][((x % 4) + 4) % 4] + 0.5) / 16;

function sprite(cv, rows, x0, y0, o = {}) {
  const h = rows.length, w = rows[0].length;
  for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) {
    const ch = rows[yy][o.flip ? w - 1 - xx : xx];
    if (ch === '.' || ch === ' ') continue;
    const c = P.code[ch];
    if (!c) throw new Error('no colour for code ' + ch);
    cv.set(x0 + xx, y0 + yy, c);
  }
  return { w, h };
}
// Turns a sprite a quarter turn clockwise, n times.
function rot(rows, n) {
  let r = rows;
  for (let i = 0; i < n; i++) {
    const h = r.length, w = r[0].length, out = [];
    for (let x = 0; x < w; x++) { let s = ''; for (let y = h - 1; y >= 0; y--) s += r[y][x]; out.push(s); }
    r = out;
  }
  return r;
}
function disc(cv, cx, cy, r, c) { for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) if (x * x + y * y <= r * r + r * 0.6) cv.set(cx + x, cy + y, c); }
// A thick line with an outline: shade[0] body, shade[1] top highlight.
function beam(cv, x0, y0, x1, y1, wdt, shade) {
  const n = Math.ceil(Math.hypot(x1 - x0, y1 - y0)) * 2 + 1;
  for (const pass of [0, 1]) for (let i = 0; i <= n; i++) {
    const t = i / n, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t;
    const r = pass === 0 ? wdt / 2 + 1 : wdt / 2;
    for (let yy = -Math.ceil(r); yy <= r; yy++) for (let xx = -Math.ceil(r); xx <= r; xx++) {
      if (xx * xx + yy * yy > r * r + 0.3) continue;
      cv.set(x + xx, y + yy, pass === 0 ? P.k : yy < 0 && shade[1] ? shade[1] : shade[0]);
    }
  }
}
// A shaded ellipse lit from the top left, with an outline. Returns its inside test.
function ell(cv, ramp, cx, cy, rx, ry, o = {}) {
  const inside = (x, y) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1;
  const L = [-0.55, -0.6, 0.58];
  for (let y = Math.floor(cy - ry - 1); y <= Math.ceil(cy + ry + 1); y++) for (let x = Math.floor(cx - rx - 1); x <= Math.ceil(cx + rx + 1); x++) {
    if (inside(x, y)) {
      const nx = (x - cx) / (rx + 0.5), ny = (y - cy) / (ry + 0.5), nz = Math.sqrt(Math.max(0, 1 - nx * nx - ny * ny));
      const i = nx * L[0] + ny * L[1] + nz * L[2];
      cv.set(x, y, ramp[Math.max(0, Math.min(3, Math.floor(i * 3.2 + 0.9 + (bay(x, y) - 0.5) * 0.6)))]);
    } else if (!o.noOutline && (inside(x + 1, y) || inside(x - 1, y) || inside(x, y + 1) || inside(x, y - 1))) {
      cv.set(x, y, (x - cx) / rx + (y - cy) / ry < -0.7 ? ramp[0] : P.k);
    }
  }
  return inside;
}
function tri(cv, A, B, T, fill, inner) {
  const d = (p, q, r) => (p[0] - r[0]) * (q[1] - r[1]) - (q[0] - r[0]) * (p[1] - r[1]);
  const ins = (x, y) => { const pt = [x, y], d1 = d(pt, A, B), d2 = d(pt, B, T), d3 = d(pt, T, A); return !((d1 < 0 || d2 < 0 || d3 < 0) && (d1 > 0 || d2 > 0 || d3 > 0)); };
  const xs = [A[0], B[0], T[0]], ys = [A[1], B[1], T[1]];
  for (let y = Math.floor(Math.min(...ys)) - 1; y <= Math.max(...ys) + 1; y++) for (let x = Math.floor(Math.min(...xs)) - 1; x <= Math.max(...xs) + 1; x++) {
    if (ins(x, y)) cv.set(x, y, inner && ins(x - 1, y) && ins(x + 1, y) && ins(x, y + 1) && ins(x, y - 1) ? inner : fill);
    else if (ins(x + 1, y) || ins(x - 1, y) || ins(x, y + 1) || ins(x, y - 1)) cv.set(x, y, P.k);
  }
}
function recolour(cv, x0, y0, x1, y1, test, from, to) {
  for (let y = Math.floor(y0); y <= y1; y++) for (let x = Math.floor(x0); x <= x1; x++) {
    if (!test(x, y)) continue;
    const i = from.indexOf(cv.get(x, y));
    if (i >= 0) cv.set(x, y, to[Math.min(i, to.length - 1)]);
  }
}

// ---------------------------------------------------------------- tools and things
const MALLET = ['kkkkkkk', 'kDDDDCk', 'kDCCCBk', 'kCBBBAk', 'kkkrkkk', '...kr..', '...kr..', '...kr..', '...kr..', '...kk..'];
const HAMMER = ['kkkkk..', 'kDCCBk.', 'kBkkkk.', '..kr...', '..ks...', '..ks...', '..kk...'];

// Small junk of the mountain (placeholders until spec 05 step 2 draws the real ~30 kinds).
const ITEMS = {
  box: ['kkkkkkkk', 'ktttDttk', 'ksssDssk', 'ksssDsrk', 'krrrrrrk', 'kkkkkkkk'],
  ball: ['..kkk..', '.kDKKk.', 'kDDKKNk', 'kDDKNNk', 'kCDKNMk', '.kCKMk.', '..kkk..'],
  car: ['..kkkk...', '.kOOkOk..', 'kNNNNNNNk', 'kNONNNNMk', 'kMMMMMMMk', '.kBk.kBk.'],
  duck: ['..kkk...', '.kHGGk..', 'kUkGpk..', '.kGGGkkk', 'kHGGGGGk', 'kGGGGGFk', '.kkkkkk.'],
  teddy: ['kk....kk', 'kskkkksk', '.kttttk.', '.ktptpk.', '.ktqqtk.', 'kkstttkk', 'ksttttsk', '.kkkkkk.'],
  book: ['kkkkkkkk', 'k133333k', 'k13DD33k', 'k133333k', 'kDDDDDDk', 'kkkkkkkk'],
  bookG: ['kkkkkkk', 'kPRRRRk', 'kPRGRRk', 'kPRRRRk', 'kDDDDDk', 'kkkkkkk'],
  can: ['.kkkk.', 'kDDDBk', 'kBDDAk', 'kKKKJk', 'kKKKJk', 'kBDBAk', 'kBDBAk', '.kkkk.'],
  sock: ['.kkk..', '.kYzk.', '.kZYk.', '.kYZk.', 'kYZYkk', 'kzYZYk', '.kkkkk'],
  bottle: ['..kk..', '..kQk.', '.kQSQk', 'kQSQQk', 'kQRQQk', 'kQRQPk', 'kQQQPk', '.kkkk.'],
};
const SUITCASE = [
  '.....kkkk.....', '.....kBBk.....', 'kkkkkkkkkkkkkk', 'kDtttttttttCDk', 'ktsssssssssssk', 'ktsssssDsssssk',
  'kkkkkkkCkkkkkk', 'ktsssssDsssrrk', 'ksrrrrrrrrrrrk', 'kCrrrrrrrrrrCk', 'kkkkkkkkkkkkkk',
];
const ARMCHAIR = [
  '.kkkkkkkkkkkk...', 'kLLKKKKKKKKKJk..', 'kLKKKKKKKKKKJk..', 'kLKKKKKKKKKKJk..', 'kkkkkkkkkkkkkkk.',
  'kLLKkLLLLLLLKKJk', 'kLKKkKKKKKKKKKJk', 'kLKKkKKKKKKKKKJk', 'kJJJkJJJJJJJJJIk', 'kkkkkkkkkkkkkkkk',
  '.kqk........kqk.', '.kkk........kkk.',
];
const CLOCK = [
  '...kkkk...', '..kssssk..', '.ksttttsk.', 'kssssssssk', 'ksskkkkssk', 'kskDDDDksk', 'kskDkDDksk',
  'kskDDkDksk', 'kskDDDDksk', 'ksskkkkssk', 'kssssssssk', 'ksrkkkkrsk', 'ksrkEEkrsk', 'ksrkFFkrsk',
  'ksrkkEkrsk', 'ksrkFEkrsk', 'ksrkGGkrsk', 'ksrkGGkrsk', 'ksrkkkkrsk', 'kssssssssk', 'ksrrrrrrsk',
  'ksrrrrrrsk', 'kssssssssk', 'kkkkkkkkkk', '.kqk..kqk.', '.kkk..kkk.',
];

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

// Things sheet: a 16x16 cell per thing, centred; one column per kind, one row per shade (darkest first).
const THING_CELL = 16;
const SHADES = [-2, -1, -1, 0, 1];
function thingsSheet() {
  const all = [...Object.values(ITEMS), SUITCASE, ARMCHAIR];
  const cv = new Canvas(THING_CELL * all.length, THING_CELL * SHADES.length);
  all.forEach((rows, col) => SHADES.forEach((shade, row) => {
    const one = new Canvas(rows[0].length, rows.length);
    sprite(one, rows, 0, 0);
    cv.paste(one, col * THING_CELL + Math.floor((THING_CELL - one.w) / 2), row * THING_CELL + Math.floor((THING_CELL - one.h) / 2), shade);
  }));
  return cv;
}
// The grandfather clock, one 16x32 cell.
function clockSheet() {
  const cv = new Canvas(16, 32);
  sprite(cv, CLOCK, Math.floor((16 - CLOCK[0].length) / 2), Math.floor((32 - CLOCK.length) / 2));
  return cv;
}

// ---------------------------------------------------------------- PNG out
function png(file, cv) {
  const raw = Buffer.alloc((cv.w * 4 + 1) * cv.h);
  for (let y = 0; y < cv.h; y++) {
    raw[y * (cv.w * 4 + 1)] = 0;
    for (let x = 0; x < cv.w; x++) {
      const c = cv.px[y * cv.w + x];
      if (c && !ENDESGA_32.includes(c)) throw new Error(`${file}: ${c} is not an Endesga 32 colour`);
      const o = y * (cv.w * 4 + 1) + 1 + x * 4;
      if (c) { raw[o] = parseInt(c.slice(1, 3), 16); raw[o + 1] = parseInt(c.slice(3, 5), 16); raw[o + 2] = parseInt(c.slice(5, 7), 16); raw[o + 3] = 255; }
    }
  }
  const crcT = []; for (let n = 0; n < 256; n++) { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; crcT[n] = c >>> 0; }
  const crc = (b) => { let c = 0xffffffff; for (const v of b) c = crcT[(c ^ v) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; };
  const chunk = (type, data) => { const l = Buffer.alloc(4); l.writeUInt32BE(data.length); const td = Buffer.concat([Buffer.from(type), data]); const c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(cv.w, 0); ihdr.writeUInt32BE(cv.h, 4); ihdr[8] = 8; ihdr[9] = 6;
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]));
}

// ---------------------------------------------------------------- every sheet
const SHEETS = { raccoons: raccoonSheet, things: thingsSheet, clock: clockSheet };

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
