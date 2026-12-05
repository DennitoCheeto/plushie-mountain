// Shared pieces of the pixel-art tools: the Endesga 32 palette and its colour roles, a canvas, drawing
// helpers and the PNG writer. Every colour a sheet uses must be one of the 32.
'use strict';
const fs = require('fs');
const zlib = require('zlib');
const path = require('path');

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

// ---------------------------------------------------------------- turning a picture
// Scale2x (EPX): doubles a picture, rounding its diagonal edges instead of making them blocky.
function scale2x(src) {
  const out = new Canvas(src.w * 2, src.h * 2);
  for (let y = 0; y < src.h; y++) for (let x = 0; x < src.w; x++) {
    const p = src.get(x, y), a = src.get(x, y - 1), b = src.get(x + 1, y), c = src.get(x - 1, y), d = src.get(x, y + 1);
    out.set(2 * x, 2 * y, c === a && c !== d && a !== b ? a : p);
    out.set(2 * x + 1, 2 * y, a === b && a !== c && b !== d ? b : p);
    out.set(2 * x, 2 * y + 1, d === c && d !== b && c !== a ? c : p);
    out.set(2 * x + 1, 2 * y + 1, b === d && b !== a && d !== c ? d : p);
  }
  return out;
}
// Pastes `src` turned by `angle` (radians, clockwise on screen, as in Godot) around its point
// (sx, sy) so that this point lands on (dx, dy) of `dst` (points are pixel corners: the middle of
// pixel (x, y) is x + 0.5, y + 0.5). Like RotSprite: the picture is blown up 8 times with Scale2x
// first, so the outlines stay unbroken and no new colours appear.
function rotPaste(dst, src, sx, sy, angle, dx, dy) {
  const big = scale2x(scale2x(scale2x(src)));
  const cos = Math.cos(angle), sin = Math.sin(angle);
  const xs = [], ys = [];
  for (const [x, y] of [[0, 0], [src.w, 0], [0, src.h], [src.w, src.h]]) {
    xs.push(dx + (x - sx) * cos - (y - sy) * sin); ys.push(dy + (x - sx) * sin + (y - sy) * cos);
  }
  for (let y = Math.floor(Math.min(...ys)) - 1; y <= Math.ceil(Math.max(...ys)) + 1; y++) for (let x = Math.floor(Math.min(...xs)) - 1; x <= Math.ceil(Math.max(...xs)) + 1; x++) {
    const px = x + 0.5 - dx, py = y + 0.5 - dy;
    const u = sx + px * cos + py * sin, v = sy - px * sin + py * cos;
    if (u < 0 || v < 0 || u >= src.w || v >= src.h) continue;
    dst.set(x, y, big.get(Math.floor(u * 8), Math.floor(v * 8)));
  }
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

module.exports = { ENDESGA_32, P, Canvas, bay, sprite, rot, disc, beam, ell, tri, recolour, scale2x, rotPaste, png };
