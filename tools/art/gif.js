// Turns the PNG frames of tools/clip.gd into an animated GIF for a pull request (spec 05 §7).
//
//   node tools/art/gif.js <frames folder> <out.gif> [shrink] [delay in 1/100 s]
//
// `shrink` keeps every n-th pixel (2 halves the size; pixel art stays sharp). Colours are matched to
// Endesga 32 plus a 6x6x6 colour cube, so the pixel art keeps its exact colours.
'use strict';
const fs = require('fs');
const zlib = require('zlib');
const path = require('path');

const ENDESGA_32 = [
  '#be4a2f', '#d77643', '#ead4aa', '#e4a672', '#b86f50', '#733e39', '#3e2731', '#a22633',
  '#e43b44', '#f77622', '#feae34', '#fee761', '#63c74d', '#3e8948', '#265c42', '#193c3e',
  '#124e89', '#0099db', '#2ce8f5', '#ffffff', '#c0cbdc', '#8b9bb4', '#5a6988', '#3a4466',
  '#262b44', '#181425', '#ff0044', '#68386c', '#b55088', '#e8b796', '#f6757a', '#c28569',
];

// Reads an 8-bit RGB or RGBA PNG (what Godot writes) into { w, h, rgb }.
function readPng(file) {
  const b = fs.readFileSync(file);
  let i = 8, w = 0, h = 0, type = 6;
  const idat = [];
  while (i < b.length) {
    const len = b.readUInt32BE(i), t = b.toString('ascii', i + 4, i + 8), d = b.subarray(i + 8, i + 8 + len);
    if (t === 'IHDR') { w = d.readUInt32BE(0); h = d.readUInt32BE(4); type = d[9]; }
    if (t === 'IDAT') idat.push(d);
    i += 12 + len;
  }
  const bpp = type === 6 ? 4 : 3, stride = w * bpp;
  const raw = zlib.inflateSync(Buffer.concat(idat));
  const px = Buffer.alloc(w * h * bpp);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)], row = raw.subarray(y * (stride + 1) + 1, (y + 1) * (stride + 1));
    for (let x = 0; x < stride; x++) {
      const a = x >= bpp ? px[y * stride + x - bpp] : 0, up = y > 0 ? px[(y - 1) * stride + x] : 0;
      const c = x >= bpp && y > 0 ? px[(y - 1) * stride + x - bpp] : 0;
      let v = row[x];
      if (f === 1) v += a; else if (f === 2) v += up; else if (f === 3) v += (a + up) >> 1;
      else if (f === 4) { const p = a + up - c, pa = Math.abs(p - a), pb = Math.abs(p - up), pc = Math.abs(p - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? up : c; }
      px[y * stride + x] = v & 255;
    }
  }
  return { w, h, bpp, px };
}

const PALETTE = [...ENDESGA_32.map((c) => [1, 3, 5].map((k) => parseInt(c.slice(k, k + 2), 16)))];
for (let r = 0; r < 6; r++) for (let g = 0; g < 6; g++) for (let b = 0; b < 6; b++) PALETTE.push([r * 51, g * 51, b * 51]);
const cache = new Map();
function index(r, g, b) {
  const key = (r << 16) | (g << 8) | b;
  let best = cache.get(key);
  if (best !== undefined) return best;
  let off = Infinity;
  PALETTE.forEach(([pr, pg, pb], i) => { const d = (pr - r) ** 2 + (pg - g) ** 2 + (pb - b) ** 2; if (d < off) { off = d; best = i; } });
  cache.set(key, best);
  return best;
}

function writeGif(file, frames, W, H, delayCs) {
  const bits = 8, out = [];
  const u16 = (v) => out.push(v & 255, v >> 8);
  out.push(...Buffer.from('GIF89a')); u16(W); u16(H); out.push(0xf0 | (bits - 1), 0, 0);
  for (let i = 0; i < 256; i++) out.push(...(PALETTE[i] || [0, 0, 0]));
  out.push(0x21, 0xff, 11, ...Buffer.from('NETSCAPE2.0'), 3, 1, 0, 0, 0);
  const minSize = 8;
  for (const data of frames) {
    out.push(0x21, 0xf9, 4, 0x04); u16(delayCs); out.push(0, 0);
    out.push(0x2c); u16(0); u16(0); u16(W); u16(H); out.push(0);
    const clear = 1 << minSize, eoi = clear + 1;
    let size = minSize + 1, next = eoi + 1, table = new Map(), acc = 0, nb = 0;
    const bytes = [];
    const emit = (code) => { acc |= code << nb; nb += size; while (nb >= 8) { bytes.push(acc & 255); acc >>>= 8; nb -= 8; } };
    emit(clear);
    let cur = data[0];
    for (let i = 1; i < data.length; i++) {
      const k = data[i], key = (cur << 8) | k, v = table.get(key);
      if (v === undefined) {
        emit(cur);
        if (next === 4096) { emit(clear); next = eoi + 1; size = minSize + 1; table = new Map(); } else { if (next >= (1 << size)) size++; table.set(key, next++); }
        cur = k;
      } else cur = v;
    }
    emit(cur); emit(eoi);
    if (nb > 0) bytes.push(acc & 255);
    out.push(minSize);
    for (let i = 0; i < bytes.length; i += 255) { const blk = bytes.slice(i, i + 255); out.push(blk.length, ...blk); }
    out.push(0);
  }
  out.push(0x3b);
  fs.writeFileSync(file, Buffer.from(out));
}

const [dir, outFile, shrinkArg, delayArg] = process.argv.slice(2);
const shrink = +(shrinkArg || 1), delay = +(delayArg || 5);
const files = fs.readdirSync(dir).filter((f) => f.endsWith('.png')).sort();
let W = 0, H = 0;
const frames = files.map((f) => {
  const { w, h, bpp, px } = readPng(path.join(dir, f));
  W = Math.floor(w / shrink); H = Math.floor(h / shrink);
  const data = new Uint8Array(W * H);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const o = ((y * shrink) * w + x * shrink) * bpp;
    data[y * W + x] = index(px[o], px[o + 1], px[o + 2]);
  }
  return data;
});
writeGif(outFile, frames, W, H, delay);
console.log(`${outFile}: ${frames.length} frames, ${W}x${H}, ${(fs.statSync(outFile).size / 1e6).toFixed(1)} MB`);
