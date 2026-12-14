// The vehicles (spec 05 §5 and §7): the haulers' handcarts, the truck, the digger and the catapult,
// all facing right (the mountain). Each one is a few parts the game puts together, so that the
// parts can move on their own: a body, a bed that tips, an arm that swings, a bucket, exhaust puffs.
// Parts that turn (the truck's bed, the digger's and the catapult's arms) are drawn once and turned
// with `rotPaste` into one picture per angle, so their pixels stay whole and unbroken.
'use strict';
const { P, Canvas, bay, disc, beam, rotPaste } = require('./pixels');
const { head } = require('./crew');
const { JUNK } = require('./things');

// ---------------------------------------------------------------- shared bits
// A box with an outline, lit from the top left; `corr` makes it corrugated metal.
function box(cv, x, y, w, h, ramp, o = {}) {
  for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) {
    const edge = xx === 0 || yy === 0 || xx === w - 1 || yy === h - 1;
    let c = ramp[1];
    if (edge) c = P.k;
    else if (yy === 1 || xx === 1) c = ramp[2];
    else if (yy === h - 2 || xx === w - 2) c = ramp[0];
    if (!edge && yy === 1 && xx <= 2 && ramp[3]) c = ramp[3];
    if (o.corr && !edge && yy > 1 && yy < h - 2 && xx > 1 && xx < w - 2) c = xx % 3 === 0 ? ramp[0] : xx % 3 === 1 ? ramp[2] : ramp[1];
    cv.set(x + xx, y + yy, c);
  }
}
function hline(cv, x0, x1, y, c) { for (let x = x0; x <= x1; x++) cv.set(x, y, c); }
function vline(cv, x, y0, y1, c) { for (let y = y0; y <= y1; y++) cv.set(x, y, c); }
// A rubber tyre with a metal hub; its bolts sit straight (frame 0) or turned an eighth (frame 1).
function tyre(cv, cx, cy, r, f) {
  disc(cv, cx, cy, r + 1, P.k); disc(cv, cx, cy, r, P.ui[1]);
  for (let a = 0; a < 12; a++) { const t = a * Math.PI / 6 + f * Math.PI / 12; cv.set(Math.round(cx + Math.cos(t) * (r - 0.5)), Math.round(cy + Math.sin(t) * (r - 0.5)), P.metal[0]); }
  disc(cv, cx, cy, r - 2, P.k); disc(cv, cx, cy, r - 3, P.metal[1]);
  const bolts = f ? [[1, 1], [-1, -1], [1, -1], [-1, 1]] : [[0, 1], [0, -1], [1, 0], [-1, 0]];
  if (r >= 5) for (const [x, y] of bolts) cv.set(cx + x, cy + y, P.metal[3]);
  cv.set(cx, cy, P.k);
}
// A wooden wagon wheel with spokes, turned a twelfth (frame 1) so that it rolls.
function spoked(cv, cx, cy, r, f) {
  for (let y = -r - 1; y <= r + 1; y++) for (let x = -r - 1; x <= r + 1; x++) {
    const d = Math.hypot(x, y), ang = Math.atan2(y, x) + f * Math.PI / 6;
    if (d > r + 0.6) continue;
    if (d > r - 0.4) cv.set(cx + x, cy + y, P.k);
    else if (d > r - 1.6) cv.set(cx + x, cy + y, y < 0 ? P.wood[2] : P.wood[1]);
    else if (d < 1.6) cv.set(cx + x, cy + y, d < 0.8 ? P.metal[3] : P.k);
    else if (Math.abs(Math.sin(ang * 3)) * d < 0.7) cv.set(cx + x, cy + y, P.wood[2]);
  }
}
// A puff of grey smoke, dithered at its rim.
function puff(cv, cx, cy, r, ramp = [P.metal[1], P.metal[2]]) {
  for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) {
    const d = Math.hypot(x, y);
    if (d > r || (d > r - 1 && bay(cx + x, cy + y) < 0.5)) continue;
    cv.set(cx + x, cy + y, x + y > r * 0.3 ? ramp[0] : ramp[1]);
  }
}
// An exhaust pipe standing up from y1 to its cap at y0.
function pipe(cv, x, y0, y1, chrome) {
  const body = chrome ? [P.metal[3], P.eyeW, P.metal[2]] : [P.metal[2], P.metal[1], P.metal[0]];
  for (let y = y0; y < y1; y++) { cv.set(x, y, P.k); cv.set(x + 1, y, body[0]); cv.set(x + 2, y, body[2]); cv.set(x + 3, y, P.k); }
  for (let xx = x - 1; xx <= x + 4; xx++) { cv.set(xx, y0, P.k); cv.set(xx, y0 + 1, xx < x + 2 ? body[1] : body[2]); cv.set(xx, y0 + 2, P.k); }
}
// A raccoon's head looking out of a window: only what is inside the glass shows.
function driver(cv, x0, y0, w, h, hx, hy, shout) {
  const glass = new Canvas(cv.w, cv.h);
  head(glass, hx, hy, 0.7, 1, P.metal, { shout });
  for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) if (glass.get(x, y)) cv.set(x, y, glass.get(x, y));
}
// Glass with a glint across it.
function glass(cv, x, y, w, h) {
  for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) {
    const edge = xx === 0 || yy === 0 || xx === w - 1 || yy === h - 1;
    cv.set(x + xx, y + yy, edge ? P.k : yy < h / 2 ? P.metal[1] : P.metal[0]);
  }
}
function glint(cv, x, y, w) {
  for (let i = 0; i < 3; i++) cv.set(x + w - 2 - i, y + 1 + i, i ? P.metal[3] : P.eyeW);
  cv.set(x + w - 2, y + 3, P.metal[3]);
}
// A cone of light, dithered thin, from (x, y) to the right.
function beamOfLight(cv, x, y, len) {
  for (let dx = 1; dx < len; dx++) for (let dy = -Math.floor(dx * 0.3); dy <= dx * 0.3; dy++) {
    const near = dx < len / 2;
    if (bay(x + dx, y + dy) < (near ? 0.3 : 0.14)) cv.set(x + dx, y + dy, near ? P.yellow[3] : P.yellow[2]);
  }
}
// Little rust spots on a metal side.
function rust(cv, x, y, w, h, seed) {
  let s = seed;
  const rnd = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; };
  for (let i = 0; i < Math.floor(w * h / 40); i++) {
    const rx = x + Math.floor(rnd() * w), ry = y + Math.floor(rnd() * h);
    for (const [a, b] of [[0, 0], [1, 0], [0, 1]]) if (cv.get(rx + a, ry + b) && cv.get(rx + a, ry + b) !== P.k && bay(rx + a, ry + b) < 0.7) cv.set(rx + a, ry + b, a + b ? P.wood[1] : P.wood[2]);
  }
}
const ORANGE = [P.yellow[0], P.yellow[1], P.yellow[2], P.yellow[3]];
const BLUE = [P.blue[0], P.blue[1], P.blue[2], P.blue[2]];

// ---------------------------------------------------------------- cells
// A picture of `size`, drawn by `draw(cv, ax, ay)` around its anchor `anchor` (a cell's own point:
// the feet, a hinge, a pivot). Throws if anything sticks out of the cell; `lowest` (optional) must
// be the lowest drawn row, so that the picture stands on its anchor.
const MARGIN = 40;
function cell(name, size, anchor, draw, lowest) {
  const [w, h] = size;
  const big = new Canvas(w + 2 * MARGIN, h + 2 * MARGIN);
  draw(big, anchor[0] + MARGIN, anchor[1] + MARGIN);
  let bottom = -1;
  for (let y = 0; y < big.h; y++) for (let x = 0; x < big.w; x++) {
    if (!big.get(x, y)) continue;
    bottom = Math.max(bottom, y - MARGIN);
    if (x < MARGIN || y < MARGIN || x >= MARGIN + w || y >= MARGIN + h) throw new Error(`${name} sticks out of its cell at ${x - MARGIN}, ${y - MARGIN}`);
  }
  if (lowest !== undefined && bottom >= 0 && bottom !== lowest) throw new Error(`${name}: lowest row ${bottom}, not ${lowest}`);
  const cv = new Canvas(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) cv.set(x, y, big.get(x + MARGIN, y + MARGIN));
  return cv;
}
// A sheet of cells, `rows` x `columns`, each drawn by `draw(cv, ax, ay, row, column)`.
function grid(name, size, anchor, rows, columns, draw, lowest) {
  const cv = new Canvas(size[0] * columns, size[1] * rows);
  for (let r = 0; r < rows; r++) for (let c = 0; c < columns; c++) {
    cv.paste(cell(`${name} ${r} ${c}`, size, anchor, (big, ax, ay) => draw(big, ax, ay, r, c), lowest), c * size[0], r * size[1]);
  }
  return cv;
}

// ---------------------------------------------------------------- the haulers' carts
// Pushed by a hauler whose feet are the anchor: the handle is where its paws are in the push frames.
// Row 0: the wheelbarrow every hauler has from the start (a battered tin tub on one wheel), row 1: a
// small wooden handcart, row 2: a bigger wagon with iron bands and three wheels. Two frames for the
// wheels turning.
const CART_CELL = [52, 22];
const CART_FOOT = [2, 21];
function barrow(cv, fx, bottom, f) {
  const x0 = fx + 12, top = bottom - 13, h = 8;
  // The shaft from the paws under the tub to the wheel's axle, and the leg it stands on.
  beam(cv, fx + 7, bottom - 11, x0 + 22, bottom - 4, 1, [P.wood[1], P.wood[2]]);
  vline(cv, x0 + 5, bottom - 6, bottom, P.k); vline(cv, x0 + 6, bottom - 6, bottom, P.wood[1]); vline(cv, x0 + 7, bottom - 6, bottom, P.k);
  // The tub: wide at the top, slanting in towards the wheel.
  for (let y = 0; y < h; y++) {
    const left = x0 + Math.floor(y * 0.4), right = x0 + 25 - y;
    for (let x = left; x <= right; x++) {
      const edge = y === 0 || y === h - 1 || x === left || x === right;
      cv.set(x, top + y, edge ? P.k : y === 1 ? P.metal[3] : y >= h - 3 || x >= right - 2 ? P.metal[1] : P.metal[2]);
    }
  }
  // Rust, and a dent.
  for (const [x, y] of [[4, 4], [5, 4], [5, 5], [13, 2], [14, 3], [13, 3]]) cv.set(x0 + x, top + y, P.wood[2]);
  cv.set(x0 + 9, top + 4, P.metal[0]); cv.set(x0 + 10, top + 5, P.metal[0]);
  spoked(cv, x0 + 23, bottom - 3, 3, f);
}
function cart(cv, fx, bottom, level, f) {
  if (level === 0) return barrow(cv, fx, bottom, f);
  const big = level >= 2;
  const x0 = fx + 13, len = big ? 34 : 24, h = big ? 10 : 8, top = bottom - 5 - h;
  // The handle from the hauler's paws down to the cart.
  beam(cv, fx + 7, bottom - 11, x0 + 1, top + 3, 1, [P.wood[1], P.wood[2]]);
  box(cv, x0, top, len, h, P.wood);
  for (let x = x0 + 4; x < x0 + len - 2; x += 5) vline(cv, x, top + 2, top + h - 2, P.wood[1]);
  hline(cv, x0, x0 + len - 1, top + 3, P.k);
  if (big) for (const x of [x0 + 2, x0 + len - 3]) vline(cv, x, top + 1, top + h - 2, P.metal[1]);
  const wheels = big ? [x0 + 6, x0 + len / 2, x0 + len - 7] : [x0 + 5, x0 + len - 6];
  for (const x of wheels) spoked(cv, Math.round(x), bottom - 3, 3, f);
}
const cartSheet = () => grid('cart', CART_CELL, CART_FOOT, 3, 2, (cv, ax, ay, r, c) => cart(cv, ax, ay, r, c), CART_FOOT[1]);

// ---------------------------------------------------------------- bundles
// What a golem stamps out of a full pile: a bale of pressed junk, two straps around it. Four of them.
const BUNDLE_CELL = [26, 18];
const BUNDLE_FOOT = [13, 17];
function bundle(cv, fx, bottom, pick) {
  const w = 24, h = 16, x0 = fx - 12, top = bottom - h + 1;
  const bits = [P.wood, P.metal, P.red, P.blue, P.yellow, P.green, P.purple, P.orange];
  // Squashed scraps of every colour, in crooked layers.
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    const corner = (x === 0 || x === w - 1) && (y === 0 || y === h - 1);
    if (corner) continue;
    const edge = x === 0 || y === 0 || x === w - 1 || y === h - 1;
    const layer = Math.floor((y + (x * (pick % 2 ? 1 : -1) + 24) / 9) / 3);
    const scrap = Math.floor((x + layer * 3 + pick * 2) / 4);
    const ramp = bits[(scrap * 5 + layer * 3 + pick * 7 + ((scrap * layer) % 3)) % bits.length];
    const seam = (x + layer * 3 + pick * 2) % 4 === 0;
    cv.set(x0 + x, top + y, edge ? P.k : seam ? ramp[0] : (scrap + layer) % 3 === 0 && y < h - 4 ? ramp[2] : y > h - 5 ? ramp[0] : ramp[1]);
  }
  // The straps and their buckles.
  for (const x of [x0 + 6, x0 + w - 8]) {
    vline(cv, x, top, bottom, P.k); vline(cv, x + 1, top, bottom, P.metal[3]); vline(cv, x + 2, top, bottom, P.k);
    cv.set(x, top + 5, P.yellow[3]); cv.set(x + 1, top + 5, P.yellow[2]); cv.set(x + 2, top + 5, P.yellow[2]);
  }
}
const bundleSheet = () => grid('bundle', BUNDLE_CELL, BUNDLE_FOOT, 1, 4, (cv, ax, ay, r, c) => bundle(cv, ax, ay, c), BUNDLE_FOOT[1]);

// ---------------------------------------------------------------- exhaust
// Puffs rising from the top of an exhaust pipe (the anchor) and drifting back: four frames, three
// puffs a third of a loop apart. Row 1 is the turbo engine: a flame first, darker smoke.
const PUFF_CELL = [20, 30];
const PUFF_AT = [12, 29];
const PUFF_FRAMES = 4;
function exhaust(cv, ax, ay, turbo, f) {
  for (const k of [0, 1, 2]) {
    const t = ((f + (k * PUFF_FRAMES) / 3) % PUFF_FRAMES) / PUFF_FRAMES;
    puff(cv, Math.round(ax - t * 7), Math.round(ay - 4 - t * 18), Math.round(1 + t * 3), turbo ? [P.metal[0], P.metal[1]] : undefined);
  }
  if (turbo) {
    const tall = f % 2 ? 3 : 2;
    for (let y = 0; y < tall; y++) { cv.set(ax, ay - 1 - y, y ? P.yellow[3] : P.yellow[2]); cv.set(ax + 1, ay - 1 - y, y === tall - 1 ? P.red[2] : P.yellow[1]); }
  }
}
const puffSheet = () => grid('puff', PUFF_CELL, PUFF_AT, 2, PUFF_FRAMES, (cv, ax, ay, r, c) => exhaust(cv, ax, ay, r === 1, c));

// ---------------------------------------------------------------- the truck
// The truck's spot is the anchor; its bed's front is BED_FRONT right of it, the bed's back bottom
// corner (the hinge) CHASSIS_TOP above the ground. Three bed sizes (TRUCK_BEDS: length, height).
const BED_FRONT = 2;
const CHASSIS_TOP = -10;
const TRUCK_BEDS = [[40, 14], [50, 16], [62, 18]];
const TRUCK_CELL = [124, 44];
const TRUCK_FOOT = [70, 43];
// Where the exhaust pipe's top is, from the truck's spot.
const TRUCK_PIPE = [BED_FRONT + 3, -41];
// The body: chassis, wheels, the blue cab with a raccoon at the wheel, hood, bumper, headlight and
// its light. Columns: wheels (two frames), then the same honking (the driver shouts, sound rings).
// Rows: each bed size, plain and with the turbo engine (chrome stacks, flame decal, a hood scoop).
function truckBody(cv, ox, bottom, bed, turbo, f, honk) {
  const [len] = TRUCK_BEDS[bed];
  const back = ox + BED_FRONT - len, front = ox + BED_FRONT;
  const cab = front + 4, cabTop = bottom - 36, hood = cab + 16;
  pipe(cv, front, bottom + TRUCK_PIPE[1], bottom - 12, turbo);
  if (turbo) pipe(cv, front - 4, bottom + TRUCK_PIPE[1] + 4, bottom - 12, true);
  // Chassis rail under the bed, with a mudflap at the back.
  for (let x = back - 1; x <= hood + 10; x++) { cv.set(x, bottom - 9, P.k); cv.set(x, bottom - 8, P.metal[0]); cv.set(x, bottom - 7, P.k); }
  for (let y = bottom - 8; y <= bottom - 2; y++) { cv.set(back - 1, y, P.k); cv.set(back, y, P.ui[1]); cv.set(back + 1, y, P.k); }
  // Cab and hood.
  box(cv, cab, cabTop, 17, 27, BLUE);
  box(cv, hood, bottom - 22, 13, 13, BLUE);
  hline(cv, hood + 1, hood + 11, bottom - 21, P.blue[2]);
  glass(cv, cab + 3, cabTop + 3, 13, 12);
  driver(cv, cab + 4, cabTop + 4, 11, 10, cab + 9, cabTop + 11, honk);
  glint(cv, cab + 3, cabTop + 3, 13, 12);
  hline(cv, cab + 1, cab + 15, cabTop + 17, P.k);
  cv.set(cab + 13, cabTop + 19, P.metal[3]); cv.set(cab + 14, cabTop + 19, P.k);
  // Mirror, beacon on the roof, grille, bumper, headlight.
  cv.set(cab + 17, cabTop + 4, P.k); cv.set(cab + 17, cabTop + 5, P.metal[2]); cv.set(cab + 17, cabTop + 6, P.k); cv.set(cab + 16, cabTop + 7, P.k);
  hline(cv, cab + 6, cab + 10, cabTop - 1, P.k); hline(cv, cab + 6, cab + 10, cabTop - 2, P.k);
  for (let x = cab + 7; x <= cab + 9; x++) cv.set(x, cabTop - 1, x === cab + 7 ? P.yellow[3] : P.yellow[2]);
  cv.set(cab + 5, cabTop - 1, P.k); cv.set(cab + 11, cabTop - 1, P.k);
  for (let y = bottom - 18; y <= bottom - 12; y += 2) hline(cv, hood + 9, hood + 11, y, P.k);
  for (let x = hood + 8; x <= hood + 15; x++) { cv.set(x, bottom - 11, P.k); cv.set(x, bottom - 10, P.metal[2]); cv.set(x, bottom - 9, P.k); }
  cv.set(hood + 12, bottom - 17, P.yellow[3]); cv.set(hood + 12, bottom - 18, P.yellow[2]); cv.set(hood + 13, bottom - 17, P.eyeW);
  beamOfLight(cv, hood + 13, bottom - 17, 18);
  if (turbo) {
    // A flame decal along the doors and the hood, and a scoop on the hood.
    const flame = [3, 4, 2, 5, 3, 4, 2, 3, 5, 2, 4, 3, 2, 4, 3, 2, 3, 2, 1, 2, 1];
    flame.forEach((tall, i) => { for (let y = 0; y < tall; y++) cv.set(cab + 2 + i, bottom - 11 - y, y === tall - 1 ? P.yellow[3] : y > 1 ? P.yellow[2] : P.red[2]); });
    box(cv, hood + 2, bottom - 25, 6, 4, P.metal);
    hline(cv, hood + 3, hood + 6, bottom - 23, P.k);
  }
  // Rust under the windows, dark wheel arches, the wheels.
  rust(cv, cab + 1, cabTop + 19, 14, 5, 7 + bed);
  const wheels = [back + 8, back + 21, front + 20];
  if (len > 55) wheels.splice(2, 0, back + 34);
  for (const wx of wheels) {
    for (let y = bottom - 13; y < bottom - 6; y++) for (let xx = -7; xx <= 7; xx++) if (xx * xx + (y - bottom + 6) ** 2 <= 49 && cv.get(wx + xx, y)) cv.set(wx + xx, y, P.k);
    tyre(cv, wx, bottom - 6, 5, f);
  }
  if (honk) {
    // Sound rings in front of the hood.
    for (const r of [3, 6]) for (let a = -0.7; a <= 0.7; a += 0.12) cv.set(Math.round(hood + 14 + Math.cos(a) * r), Math.round(bottom - 26 + Math.sin(a) * r), r === 3 ? P.yellow[3] : P.yellow[2]);
  }
}
const truckSheet = () => grid('truck', TRUCK_CELL, TRUCK_FOOT, TRUCK_BEDS.length * 2, 4, (cv, ax, ay, r, c) => truckBody(cv, ax, ay, r >> 1, r % 2 === 1, c % 2, c >= 2), TRUCK_FOOT[1]);

// The bed, its hinge (the back bottom corner) the anchor. Columns: upright with the heap at each
// step (0 empty .. HEAP_STEPS full), then tipped up TIP_PICTURES steps with the load sliding out
// the back, then the same steps empty. A row per bed size.
const HEAP_STEPS = 5;
const TIP_PICTURES = 3;
const TIP_ANGLE = 0.7;
const BED_CELL = [92, 80];
const BED_HINGE = [24, 66];
const JUNK_NAMES = Object.keys(JUNK);
// Where the things of a full heap lie in a bed: three layers, bottom first, each one shorter.
function heapSlots(len, height) {
  const slots = [];
  const across = Math.floor(len / 12);
  for (let layer = 0; layer < 3; layer++) {
    const n = across - layer;
    for (let i = 0; i < n; i++) {
      const x = Math.round(((i + 0.5 + layer * 0.5) * (len - 4)) / across) + 2;
      slots.push({ x, y: -height + 8 - layer * 6, pic: JUNK_NAMES[(len * 7 + layer * 5 + i * 11) % JUNK_NAMES.length] });
    }
  }
  return slots;
}
// The bed upright, its hinge at (0, 0) of a picture drawn at (ox, oy): things first (inside, only
// their tops show), then the corrugated walls.
function bedPicture(bed, things, slide) {
  const [len, height] = TRUCK_BEDS[bed];
  const ox = 2, oy = 40;
  const cv = new Canvas(len + 4, oy + 2);
  for (const slot of things) {
    const pic = JUNK[slot.pic]();
    cv.paste(pic, ox + Math.max(1, slot.x - slide) - Math.floor(pic.w / 2), oy + slot.y - pic.h + 1);
  }
  box(cv, ox, oy - height + 1, len, height, P.metal, { corr: true });
  for (let x = ox + 1; x < ox + len - 1; x++) { cv.set(x, oy - height + 2, P.metal[3]); cv.set(x, oy - height + 3, P.k); }
  rust(cv, ox + 2, oy - height + 5, len - 4, height - 7, 31 + bed);
  // The tailgate at the back with its hinge bolts.
  vline(cv, ox + 2, oy - height + 3, oy - 1, P.k);
  for (let y = oy - height + 5; y < oy - 1; y += 4) cv.set(ox + 1, y, P.metal[3]);
  return { cv, hx: ox, hy: oy };
}
function truckBed(cv, ax, ay, bed, column) {
  const [len, height] = TRUCK_BEDS[bed];
  const slots = heapSlots(len, height);
  let things = [], angle = 0, slide = 0;
  if (column <= HEAP_STEPS) things = slots.slice(0, Math.round((slots.length * column) / HEAP_STEPS));
  else {
    const step = (column - HEAP_STEPS - 1) % TIP_PICTURES + 1, loaded = column <= HEAP_STEPS + TIP_PICTURES;
    angle = -TIP_ANGLE * step / TIP_PICTURES;
    if (loaded) {
      // The load slides to the back; at the top the first things tumble out into the press.
      slide = step * 3;
      things = slots.slice(step === TIP_PICTURES ? 2 : 0);
      if (step >= 2) {
        const out = step === TIP_PICTURES ? [[-9, 4, 0], [-4, 10, 3]] : [[-6, -2, 1]];
        for (const [x, y, k] of out) { const pic = JUNK[slots[k].pic](); cv.paste(pic, ax + x - Math.floor(pic.w / 2), ay + y - pic.h); }
      }
    }
  }
  const p = bedPicture(bed, things, slide);
  rotPaste(cv, p.cv, p.hx, p.hy + 1, angle, ax, ay + 1);
}
const bedSheet = () => grid('truck_bed', BED_CELL, BED_HINGE, TRUCK_BEDS.length, HEAP_STEPS + 1 + 2 * TIP_PICTURES, truckBed);

// ---------------------------------------------------------------- the digger
// The digger's spot is the anchor. The arm is hinged at DIGGER_PIVOT, behind the cab; the bucket
// hangs from the arm's end, DIGGER_BOOM away. Columns: the tracks (two frames) x the beacon (off,
// on).
const DIGGER_CELL = [60, 50];
const DIGGER_FOOT = [30, 49];
const DIGGER_PIVOT = [-6, -33];
const DIGGER_PIPE = [-19, -37];
const DIGGER_BOOM = 96;
function diggerBody(cv, ox, bottom, f, beacon) {
  pipe(cv, ox + DIGGER_PIPE[0] - 1, bottom + DIGGER_PIPE[1], bottom - 22, false);
  // Tracks: a long loop with links that move along, rollers inside.
  const ty = bottom - 6, left = ox - 20, right = ox + 20;
  const inT = (x, y) => { const cx = Math.max(left, Math.min(right, x)); return (x - cx) ** 2 + (y - ty) ** 2 <= 36; };
  for (let y = bottom - 13; y <= bottom; y++) for (let x = left - 8; x <= right + 8; x++) {
    if (inT(x, y)) {
      const rim = !inT(x, y - 1) || !inT(x, y + 1) || !inT(x - 1, y) || !inT(x + 1, y);
      cv.set(x, y, rim ? ((x + y + f) % 2 ? P.metal[2] : P.metal[0]) : P.ui[1]);
    } else if (inT(x + 1, y) || inT(x - 1, y) || inT(x, y + 1) || inT(x, y - 1)) cv.set(x, y, P.k);
  }
  for (const wx of [left, right]) {
    disc(cv, wx, ty, 4, P.k); disc(cv, wx, ty, 3, P.metal[1]); disc(cv, wx, ty, 1, P.metal[0]);
    for (const [x, y] of f ? [[2, 2], [-2, -2], [2, -2], [-2, 2]] : [[0, 3], [0, -3], [3, 0], [-3, 0]]) cv.set(wx + x, ty + y, P.k);
  }
  for (let wx = left + 8; wx < right - 4; wx += 8) { disc(cv, wx, ty + 1, 2, P.k); cv.set(wx, ty + 1, f ? P.metal[2] : P.metal[3]); }
  // The body with a hazard-striped counterweight at the back and vents at the front.
  box(cv, ox - 24, bottom - 25, 47, 13, ORANGE);
  for (let y = bottom - 24; y < bottom - 13; y++) for (let x = ox - 23; x < ox - 14; x++) cv.set(x, y, (x + y) % 6 < 3 ? P.k : P.yellow[2]);
  for (let y = bottom - 22; y < bottom - 14; y += 2) hline(cv, ox + 16, ox + 20, y, P.k);
  // The arm's foot behind the cab, its pin at the pivot.
  box(cv, ox + DIGGER_PIVOT[0] - 5, bottom + DIGGER_PIVOT[1] - 4, 10, 14, ORANGE);
  disc(cv, ox + DIGGER_PIVOT[0], bottom + DIGGER_PIVOT[1], 2, P.k); cv.set(ox + DIGGER_PIVOT[0], bottom + DIGGER_PIVOT[1], P.metal[3]);
  // The cab with a raccoon at the controls, and a beacon on the roof.
  const cab = ox - 1, top = bottom - 44;
  box(cv, cab, top, 20, 20, ORANGE);
  glass(cv, cab + 3, top + 3, 14, 12);
  driver(cv, cab + 4, top + 4, 12, 10, cab + 10, top + 11, false);
  glint(cv, cab + 3, top + 3, 14);
  hline(cv, cab + 1, cab + 18, top + 16, P.yellow[0]);
  const light = beacon ? [P.red[3], P.red[2], P.red[1]] : [P.red[1], P.red[0], P.red[0]];
  hline(cv, cab + 7, cab + 11, top - 1, P.k); hline(cv, cab + 7, cab + 11, top - 3, P.k);
  for (let x = cab + 8; x <= cab + 10; x++) cv.set(x, top - 2, light[x - cab - 8]);
  cv.set(cab + 7, top - 2, P.k); cv.set(cab + 11, top - 2, P.k);
  if (beacon) for (const [x, y] of [[5, -3], [13, -3], [4, -1], [14, -1]]) cv.set(cab + x, top + y, P.red[3]);
}
const diggerSheet = () => grid('digger', DIGGER_CELL, DIGGER_FOOT, 1, 4, (cv, ax, ay, r, c) => diggerBody(cv, ax, ay, c % 2, c >= 2), DIGGER_FOOT[1]);

// The arm, from its pin at the pivot (the anchor) to the bucket pin DIGGER_BOOM away, one picture
// per angle of DIGGER_ANGLES (Godot's angles: 0 points at the mountain, negative is up).
const DIGGER_ANGLES = { from: -3.05, to: 0.3, count: 32 };
const ARM_CELL = [212, 144];
const ARM_PIVOT = [106, 106];
function diggerArm() {
  const len = DIGGER_BOOM, oy = 14;
  const cv = new Canvas(len + 10, 28);
  const knee = [Math.round(len * 0.55), oy - 6];
  // The boom and the stick, each with its hydraulic ram on top.
  beam(cv, 4, oy, knee[0], knee[1], 8, [P.yellow[1], P.yellow[2]]);
  beam(cv, knee[0], knee[1], len + 4, oy, 5, [P.yellow[1], P.yellow[2]]);
  beam(cv, 12, oy - 4, knee[0] - 8, knee[1] - 3, 1, [P.metal[3]]);
  beam(cv, knee[0] + 5, knee[1] - 3, len - 8, oy - 3, 1, [P.metal[3]]);
  for (const [x, y] of [[4, oy], knee, [len + 4, oy]]) { disc(cv, x, y, 2, P.k); cv.set(x, y, P.metal[3]); }
  return { cv, px: 4, py: oy };
}
function diggerAngle(i) { return DIGGER_ANGLES.from + ((DIGGER_ANGLES.to - DIGGER_ANGLES.from) * i) / (DIGGER_ANGLES.count - 1); }
const ARM_COLUMNS = 8;
function diggerArmSheet() {
  const arm = diggerArm(), rows = Math.ceil(DIGGER_ANGLES.count / ARM_COLUMNS);
  const cv = new Canvas(ARM_CELL[0] * ARM_COLUMNS, ARM_CELL[1] * rows);
  for (let i = 0; i < DIGGER_ANGLES.count; i++) {
    const one = cell(`digger_arm ${i}`, ARM_CELL, ARM_PIVOT, (big, ax, ay) => rotPaste(big, arm.cv, arm.px + 0.5, arm.py + 0.5, diggerAngle(i), ax + 0.5, ay + 0.5));
    cv.paste(one, (i % ARM_COLUMNS) * ARM_CELL[0], Math.floor(i / ARM_COLUMNS) * ARM_CELL[1]);
  }
  return cv;
}

// The bucket, hanging from its pin (the anchor). Rows: the three bucket sizes; columns: empty, full
// (junk heaped in it), tipping out (turned over, junk falling out).
const BUCKET_CELL = [56, 52];
const BUCKET_PIN = [28, 24];
const BUCKETS = [[13, 10], [16, 12], [19, 14]];
// A scoop seen from the side: open at the top, a flat front with teeth, the back and bottom one
// round curve. The pin is over its back.
function bucketPicture(size, full) {
  const [w, h] = BUCKETS[size];
  const x0 = 2, y0 = 9, cv = new Canvas(w + 8, h + 14);
  const inB = (x, y) => x >= 0 && y >= 0 && x < w && y < h && ((x - (w - 1)) / w) ** 2 + (y / h) ** 2 <= 1;
  if (full) {
    const bits = [[P.red[2], P.red[1]], [P.blue[2], P.blue[1]], [P.green[3], P.green[2]], [P.yellow[3], P.yellow[2]], [P.purple[2], P.purple[1]]];
    const n = Math.floor((w - 2) / 3);
    for (let i = 0; i < n; i++) {
      const bx = x0 + 2 + i * 3, by = y0 - 2 - (i > 0 && i < n - 1 ? 1 + (i % 2) : 0), [a, b] = bits[(i + size) % bits.length];
      for (let dy = -1; dy <= 2; dy++) for (let dx = -1; dx <= 2; dx++) if (!cv.get(bx + dx, by + dy)) cv.set(bx + dx, by + dy, P.k);
      cv.set(bx, by, a); cv.set(bx + 1, by, b); cv.set(bx, by + 1, b); cv.set(bx + 1, by + 1, b);
    }
  }
  for (let y = -1; y <= h; y++) for (let x = -1; x <= w; x++) {
    if (inB(x, y)) {
      const rim = !inB(x - 1, y) || !inB(x + 1, y) || !inB(x, y + 1);
      const lit = (x - (w - 1)) / w * -0.6 + (y / h) * -0.8 + 0.5;
      cv.set(x0 + x, y0 + y, rim ? P.k : y === 0 ? (full ? P.k : P.ui[0]) : y === 1 ? P.yellow[3] : lit > 0.35 ? P.yellow[2] : P.yellow[1]);
    }
  }
  // Teeth at the front bottom, a rib down the side.
  for (let i = 0; i < 3; i++) { cv.set(x0 + w, y0 + h - 1 - i * 2, P.k); cv.set(x0 + w + 1, y0 + h - 1 - i * 2, P.metal[3]); cv.set(x0 + w + 2, y0 + h - 1 - i * 2, P.k); }
  vline(cv, x0 + w - 4, y0 + 2, y0 + h - 3, P.yellow[0]);
  // The link up to the pin.
  const px = x0 + 3;
  for (let y = y0 - 6; y < y0; y++) { cv.set(px - 1, y, P.k); cv.set(px, y, P.metal[2]); cv.set(px + 1, y, P.k); }
  return { cv, px, py: y0 - 6 };
}
function bucket(cv, ax, ay, size, state) {
  if (state < 2) { const p = bucketPicture(size, state === 1); cv.paste(p.cv, ax - p.px, ay - p.py); return; }
  // Turned over the bed, the junk dropping out of it.
  const p = bucketPicture(size, false);
  rotPaste(cv, p.cv, p.px + 0.5, p.py + 0.5, 2.3, ax + 0.5, ay + 0.5);
  const fall = [[P.red[2], -6, 6], [P.blue[2], -2, 11], [P.green[3], -8, 15], [P.yellow[3], -3, 20], [P.purple[2], -7, 24]];
  for (const [c, x, y] of fall) { for (let dy = -1; dy <= 2; dy++) for (let dx = -1; dx <= 2; dx++) cv.set(ax + x + dx, ay + y + dy, P.k); cv.set(ax + x, ay + y, c); cv.set(ax + x + 1, ay + y, c); cv.set(ax + x, ay + y + 1, c); cv.set(ax + x + 1, ay + y + 1, P.down[c]); }
}
const bucketSheet = () => grid('bucket', BUCKET_CELL, BUCKET_PIN, BUCKETS.length, 3, bucket);

// ---------------------------------------------------------------- the catapult
// The catapult's spot is the anchor; the arm turns at CATAPULT_PIVOT. Columns: the wheels (two
// frames). Rows: plain, with the spring winch.
const CATAPULT_CELL = [60, 48];
const CATAPULT_FOOT = [30, 47];
const CATAPULT_PIVOT = [-2, -36];
function catapultFrame(cv, ox, bottom, spring, f) {
  const pvx = ox + CATAPULT_PIVOT[0], pvy = bottom + CATAPULT_PIVOT[1];
  // The back post of the A-frame, behind the cart bed.
  beam(cv, ox - 13, bottom - 12, pvx, pvy, 3, [P.wood[0], P.wood[1]]);
  box(cv, ox - 24, bottom - 15, 48, 6, P.wood);
  for (let x = ox - 20; x < ox + 22; x += 8) { cv.set(x, bottom - 13, P.metal[2]); cv.set(x, bottom - 12, P.metal[0]); }
  // The stop the arm lies on, at the back.
  box(cv, ox - 24, bottom - 22, 6, 8, P.wood);
  hline(cv, ox - 24, ox - 19, bottom - 20, P.k);
  // The winch with its rope.
  disc(cv, ox - 14, bottom - 19, 3, P.k); disc(cv, ox - 14, bottom - 19, 2, P.wood[3]);
  for (let y = -2; y <= 2; y++) cv.set(ox - 14 + (y & 1), bottom - 19 + y, P.wood[1]);
  if (spring) {
    // A big coil spring from the bed up towards the arm.
    for (let i = 0; i < 6; i++) {
      const y = bottom - 16 - i * 3;
      beam(cv, ox - 9, y, ox - 3, y - 2, 1, [P.teal[1], P.teal[2]]);
    }
    hline(cv, ox - 10, ox - 2, bottom - 15, P.metal[1]);
  }
  // The front post and the cross bar, the rope bundle at the pivot.
  beam(cv, ox + 10, bottom - 12, pvx, pvy, 3, [P.wood[1], P.wood[2]]);
  beam(cv, ox - 9, bottom - 23, ox + 6, bottom - 23, 2, [P.wood[1], P.wood[2]]);
  disc(cv, pvx, pvy, 4, P.k); disc(cv, pvx, pvy, 3, P.wood[3]);
  for (let y = -3; y <= 3; y++) for (let x = -3; x <= 3; x++) if (x * x + y * y <= 9 && (x + y + 8) % 3 === 0) cv.set(pvx + x, pvy + y, P.wood[1]);
  cv.set(pvx, pvy, P.metal[3]);
  for (const x of [ox - 16, ox + 16]) spoked(cv, x, bottom - 6, 6, f);
}
const catapultSheet = () => grid('catapult', CATAPULT_CELL, CATAPULT_FOOT, 2, 2, (cv, ax, ay, r, c) => catapultFrame(cv, ax, ay, r === 1, c), CATAPULT_FOOT[1]);

// The throwing arm from the pivot (the anchor) to the cup, one picture per angle of
// CATAPULT_ANGLES. The cup opens to the arm's left side, so that it opens upwards while the arm
// lies back and points at the mountain when it flings. A row per arm length.
const CATAPULT_ARMS = [44, 58];
const CATAPULT_ANGLES = { from: 2.85, to: 5.35, count: 16 };
const THROW_CELL = [136, 136];
const THROW_PIVOT = [68, 68];
function throwArm(len) {
  const oy = 9;
  const cv = new Canvas(len + 12, 18);
  beam(cv, 2, oy, len - 4, oy, 4, [P.wood[2], P.wood[3]]);
  for (const t of [0.3, 0.65]) { const x = Math.round(2 + (len - 2) * t); for (let d = -3; d <= 3; d++) cv.set(x, oy + d, Math.abs(d) === 3 ? P.k : P.metal[2]); }
  // The cup: a metal bowl on the arm's end, round above the arm in the picture and open below it.
  for (let x = -8; x <= 8; x++) {
    const deep = Math.round(Math.sqrt(Math.max(0, 1 - (x / 8.5) ** 2)) * 6);
    for (let y = -1; y <= deep; y++) cv.set(len + x, oy - y, y === deep || y === -1 || Math.abs(x) === 8 ? P.k : y === 0 ? P.metal[3] : y > deep - 2 ? P.metal[1] : P.metal[2]);
  }
  return { cv, px: 2, py: oy };
}
function catapultAngle(i) { return CATAPULT_ANGLES.from + ((CATAPULT_ANGLES.to - CATAPULT_ANGLES.from) * i) / (CATAPULT_ANGLES.count - 1); }
const throwSheet = () => {
  const arms = CATAPULT_ARMS.map(throwArm);
  return grid('catapult_arm', THROW_CELL, THROW_PIVOT, CATAPULT_ARMS.length, CATAPULT_ANGLES.count, (cv, ax, ay, r, c) => rotPaste(cv, arms[r].cv, arms[r].px + 0.5, arms[r].py + 0.5, catapultAngle(c), ax + 0.5, ay + 0.5));
};

module.exports = {
  sheets: {
    cart: cartSheet, bundle: bundleSheet, puff: puffSheet, truck: truckSheet, truck_bed: bedSheet, digger: diggerSheet,
    digger_arm: diggerArmSheet, bucket: bucketSheet, catapult: catapultSheet, catapult_arm: throwSheet,
  },
  box, hline, vline, tyre, puff, pipe, rust, grid,
};
