// The base, all built from junk (spec 05 §6 and §7): the bathtub den, the press and the car crusher,
// the oil-drum fire, the woodpile, the trash-can bunks, the garage, the sorting table, the string
// lights, the crooked factory, the fridge tower, the boiler furnace, the fair, the trophy museum with
// its pedestals, and the diamonds that pop out of the press.
//
// A building's sheet has two rows: its animation while it stands (smoke, fire, sparks, a turning
// wheel, "Z z"), then the four steps the builders put it up in: bare scaffolding, a quarter, half and
// three quarters of it, always in scaffolding. Every picture stands on the middle of its cell's
// bottom row (the anchor). Layouts are mirrored in `PixelArt` (src/art/pixel_art.gd).
'use strict';
const { P, Canvas, bay, disc, tri, beam, sprite } = require('./pixels');
const { box, hline, vline, puff, pipe, rust, grid } = require('./vehicles');

const STEPS = 4;
const CARD = ['#733e39', '#b86f50', '#c28569', '#e4a672'];
const WHITE = [P.metal[1], P.metal[2], P.metal[3], P.eyeW];
const STONE = [P.metal[0], P.metal[1], P.metal[2], P.metal[3]];

// ---------------------------------------------------------------- small helpers
function fill(cv, x, y, w, h, c) { for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) cv.set(x + xx, y + yy, c); }
function line(cv, x0, y0, x1, y1, c) {
  x0 = Math.round(x0); y0 = Math.round(y0); x1 = Math.round(x1); y1 = Math.round(y1);
  const dx = Math.abs(x1 - x0), dy = -Math.abs(y1 - y0), sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1;
  let err = dx + dy;
  for (;;) {
    cv.set(x0, y0, c);
    if (x0 === x1 && y0 === y1) return;
    const e2 = 2 * err;
    if (e2 >= dy) { err += dy; x0 += sx; }
    if (e2 <= dx) { err += dx; y0 += sy; }
  }
}
// A small hash in 0..1, the same every time for the same number.
function rnd(n) { let s = (n * 2654435761) >>> 0; s ^= s >>> 13; s = Math.imul(s, 1274126177) >>> 0; s ^= s >>> 16; return (s >>> 8) / 16777216; }
// A lit window in a dark frame: bright at the top, warmer below; `bar` splits it in two.
function lit(cv, x, y, w, h, o = {}) {
  for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) {
    const edge = xx === 0 || yy === 0 || xx === w - 1 || yy === h - 1;
    let c = edge ? P.k : yy <= (h - 2) / 2 ? P.yellow[3] : P.yellow[2];
    if (!edge && o.bar && xx === Math.floor(w / 2)) c = P.k;
    cv.set(x + xx, y + yy, c);
  }
}
// A round lit window (a porthole).
function roundLit(cv, cx, cy, r) {
  disc(cv, cx, cy, r, P.k);
  for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) {
    if (x * x + y * y > (r - 1) * (r - 1) + (r - 1) * 0.6) continue;
    cv.set(cx + x, cy + y, y > 0 ? P.yellow[2] : P.yellow[3]);
  }
  cv.set(cx - Math.ceil(r / 2), cy - Math.ceil(r / 2) + 1, P.eyeW);
}
// Grey smoke rising from (x, y): three puffs that grow and drift; the four frames loop.
function smoke(cv, x, y, f) {
  for (let i = 0; i < 3; i++) {
    const k = i * 4 + f;
    puff(cv, x + Math.round(k * 0.45), y - 1 - Math.round(k * 1.35), 1 + Math.floor(k / 5));
  }
}
// Flames standing on row `by`, `half` wide to each side, about `tall` high; each frame flickers.
function flames(cv, cx, by, half, tall, f) {
  for (let x = -half; x <= half; x++) {
    const shape = 1 - Math.abs(x) / (half + 1);
    const h = Math.max(1, Math.round(tall * shape * (0.55 + 0.6 * rnd(x * 7 + f * 31 + 3))));
    for (let y = 0; y < h; y++) {
      const t = y / h + Math.abs(x) / (half + 1) * 0.35;
      cv.set(cx + x, by - y, t > 0.85 ? P.red[2] : t > 0.6 ? P.yellow[1] : t > 0.3 ? P.yellow[2] : P.yellow[3]);
    }
  }
  for (let i = 0; i < 2; i++) {
    const ex = cx + Math.round((rnd(f * 13 + i * 5) - 0.5) * half * 2), ey = by - tall - 1 - Math.floor(rnd(f * 7 + i + 40) * 4);
    cv.set(ex, ey, i ? P.yellow[2] : P.yellow[1]);
  }
}
// "Z z": sleepy letters rising from (x, y), small ones first; the four frames loop.
const Z_SMALL = ['###', '.#.', '###'];
const Z_BIG = ['####', '..#.', '.#..', '####'];
function zzz(cv, x, y, f) {
  for (let i = 0; i < 3; i++) {
    const k = i * 4 + f, z = k < 5 ? Z_SMALL : Z_BIG, c = k < 9 ? P.metal[3] : P.metal[2];
    const zx = x + Math.round(k * 0.5), zy = y - Math.round(k * 1.5) - z.length;
    z.forEach((row, yy) => [...row].forEach((ch, xx) => { if (ch === '#') cv.set(zx + xx, zy + yy, c); }));
  }
}
// A cog with `teeth` teeth, turned by `angle`; outlined, lit from the top left, a hole in the hub.
function gear(cv, cx, cy, r, teeth, angle) {
  const inside = (x, y) => {
    const d = Math.hypot(x - cx, y - cy), a = Math.atan2(y - cy, x - cx) - angle;
    return d <= (Math.cos(a * teeth) > 0.1 ? r : r - 2) + 0.3;
  };
  for (let y = cy - r - 1; y <= cy + r + 1; y++) for (let x = cx - r - 1; x <= cx + r + 1; x++) {
    const d = Math.hypot(x - cx, y - cy);
    if (inside(x, y)) cv.set(x, y, d < 1.5 ? P.k : d < 2.6 ? P.metal[3] : x - cx + y - cy < 0 ? P.metal[2] : P.metal[1]);
    else if (inside(x + 1, y) || inside(x - 1, y) || inside(x, y + 1) || inside(x, y - 1)) cv.set(x, y, P.k);
  }
}

// ---------------------------------------------------------------- scaffolding and build steps
// Wooden poles at both sides (and one in the middle of a wide building), planks across every eight
// rows and a plank on top of what already stands.
function scaffold(cv, l, r, top, ay, cut) {
  const poles = [l, r - 1];
  if (r - l > 34) poles.push(Math.round((l + r) / 2));
  // A brace across each bay between two poles, the other way round in every other band.
  const xs = [...poles].sort((a, b) => a - b);
  for (let y = ay, band = 0; y - 8 >= top - 2; y -= 8, band++) for (let i = 0; i + 1 < xs.length; i++) {
    const flip = (band + i) % 2;
    line(cv, xs[i] + 2, flip ? y - 1 : y - 7, xs[i + 1] - 1, flip ? y - 7 : y - 1, P.wood[0]);
  }
  for (const x of poles) for (let y = top - 2; y <= ay; y++) { cv.set(x, y, P.wood[2]); cv.set(x + 1, y, P.wood[1]); }
  const plank = (y) => { hline(cv, l - 1, r, y, P.wood[3]); hline(cv, l - 1, r, y + 1, P.wood[1]); };
  for (let y = ay - 7; y >= top; y -= 8) plank(y);
  if (cut <= ay && cut > top) plank(cut - 2);
}
// What the builders have put up after `step` quarters: the bottom of the still picture, in scaffolding.
function buildStep(cv, ax, ay, step, drawStill) {
  const still = new Canvas(cv.w, cv.h);
  drawStill(still, ax, ay);
  let top = Infinity, left = Infinity, right = -Infinity;
  for (let y = 0; y < still.h; y++) for (let x = 0; x < still.w; x++) if (still.get(x, y)) { top = Math.min(top, y); left = Math.min(left, x); right = Math.max(right, x); }
  const cut = ay + 1 - Math.round((ay - top + 1) * step / STEPS);
  for (let y = cut; y <= ay; y++) for (let x = 0; x < still.w; x++) if (still.get(x, y)) cv.set(x, y, still.get(x, y));
  scaffold(cv, left - 2, right + 3, top, ay, cut);
}
// A building's sheet: row 0 its `frames` pictures standing, row 1 the build steps. The anchor is
// the middle of the cell's bottom row. `draw(cv, ax, ay, frame, still)`; still: no smoke or sparks.
function buildingSheet(name, size, frames, draw) {
  const foot = [Math.floor(size[0] / 2), size[1] - 1];
  return grid(name, size, foot, 2, Math.max(frames, STEPS), (cv, ax, ay, r, c) => {
    if (r === 0) { if (c < frames) draw(cv, ax, ay, c, false); return; }
    if (c < STEPS) buildStep(cv, ax, ay, c, (t, x, y) => draw(t, x, y, 0, true));
  }, foot[1]);
}

// ---------------------------------------------------------------- the den (tent, more tents)
// An upturned bathtub with gold claw feet on cardboard walls, a door with a striped curtain, a round
// lit window and a stovepipe that smokes.
function den(cv, ax, ay, f, still, small, low) {
  const w = small ? 28 : 40, wh = small ? 12 : 17, x0 = ax - w / 2, top = ay - wh + 1;
  box(cv, x0, top, w, wh, CARD);
  // Tape over the seams of the boxes.
  for (const x of small ? [x0 + 17] : [x0 + 15, x0 + 27]) for (let y = top + 1; y < ay; y++) if (bay(x, y) < 0.75) cv.set(x, y, P.orange[3]);
  const dw = small ? 6 : 8, dh = small ? 8 : 11, dx = x0 + (small ? 4 : 5);
  fill(cv, dx, ay - dh + 1, dw, dh, P.k);
  for (let y = ay - dh + 2; y <= ay; y++) for (let x = dx + 1; x < dx + dw - 1; x++) cv.set(x, y, (x - dx) % 2 ? P.red[2] : P.orange[3]);
  // The curtain is pulled aside at the bottom: warm light inside.
  for (let y = ay - 2; y <= ay; y++) for (let x = dx + 2; x < dx + dw - 2; x++) cv.set(x, y, P.yellow[y === ay ? 2 : 3]);
  roundLit(cv, x0 + w - (small ? 7 : 10), top + (small ? 5 : 7), small ? 2 : 3);
  // The bathtub, upside down, its rim a little wider than the walls.
  const tw = w + 6, th = small ? 6 : 8, tx = ax - tw / 2, ttop = top - th + 1;
  for (let i = 0; i < th; i++) {
    const inset = i === 0 ? 3 : i === 1 ? 1 : 0, y = ttop + i;
    for (let x = tx + inset; x < tx + tw - inset; x++) {
      const edge = x === tx + inset || x === tx + tw - inset - 1 || i === 0 || i === th - 1;
      cv.set(x, y, edge ? P.k : i === 1 ? (x < tx + tw * 0.4 ? P.eyeW : P.metal[3]) : i === th - 2 ? P.metal[1] : P.metal[2]);
    }
    if (i === 0) { cv.set(tx + 2, y + 1, P.k); cv.set(tx + tw - 3, y + 1, P.k); }
  }
  hline(cv, tx - 1, tx + tw, ay - wh, P.k);
  // Gold claw feet, sticking up.
  for (const fx of [tx + 3, tx + tw - 5]) {
    fill(cv, fx - 1, ttop - 3, 4, 3, P.k);
    cv.set(fx, ttop - 2, P.yellow[3]); cv.set(fx + 1, ttop - 2, P.yellow[2]); cv.set(fx, ttop - 1, P.yellow[2]); cv.set(fx + 1, ttop - 1, P.yellow[1]);
  }
  // `low`: another den stands on top (spec 06 §10): a plank deck on the claw feet, no stovepipe.
  if (low) { deck(cv, tx - 2, tx + tw + 1, ttop - 5); return; }
  const px = small ? ax + 2 : ax + 5, ptop = ttop - (small ? 5 : 8);
  pipe(cv, px, ptop, ttop, false);
  if (!still) smoke(cv, px + 1, ptop - 1, f);
}

// A deck of planks from `l` to `r`, its top row `y`: the floor a stacked building stands on.
function deck(cv, l, r, y) {
  hline(cv, l, r, y, P.wood[3]);
  hline(cv, l, r, y + 1, P.wood[1]);
  for (const x of [l, r]) { cv.set(x, y, P.k); cv.set(x, y + 1, P.k); }
  for (let x = l + 3; x < r - 1; x += 7) cv.set(x, y, P.metal[2]);
}

// ---------------------------------------------------------------- the press and the car crusher
// Level 0: a small corrugated box with a crank and a hopper leaning over the doorstep. Bought
// bigger presses: a car crusher, wider each time. Four frames of pressing (the crank turns; the ram
// comes down on the car and squashes it). The diamonds come out of a chute at the bottom left.
const PRESS_CELL = [72, 60];
const PRESS_FOOT = [36, 59];
const PRESS_WIDTHS = [24, 44, 52, 60];
function chute(cv, x, ay) {
  // A short slide down to the ground, a diamond on it.
  for (let i = 0; i < 4; i++) { cv.set(x + 3 - i, ay - 5 + i, P.k); cv.set(x + 4 - i, ay - 5 + i, P.teal[1]); cv.set(x + 4 - i, ay - 4 + i, P.k); }
  cv.set(x + 2, ay - 4, P.teal[2]); cv.set(x + 1, ay - 3, P.eyeW);
}
function press(cv, ax, ay, f) {
  const w = PRESS_WIDTHS[0], x0 = ax - w / 2, top = ay - 17;
  // The hopper, leaning right over the doorstep, behind the box.
  for (let i = 0; i <= 11; i++) {
    const y = top - i + 1, l = x0 + 8 + Math.round(i * 0.5), r = x0 + 18 + Math.round(i * 1.5);
    for (let x = l; x <= r; x++) cv.set(x, y, x === l || x === r || i === 11 ? P.k : i === 10 ? P.metal[3] : x < l + 3 ? P.metal[2] : P.metal[1]);
  }
  box(cv, x0, top, w, 18, P.metal, { corr: true });
  rust(cv, x0 + 1, top + 1, w - 2, 16, 3);
  // A little hatch with a gauge light.
  box(cv, x0 + 3, top + 3, 7, 5, P.purple);
  cv.set(x0 + 5, top + 5, f % 2 ? P.green[3] : P.red[2]);
  // The crank: a wheel with four spokes, its handle going round.
  const cx = x0 + 15, cy = top + 10, a = f * Math.PI / 2;
  disc(cv, cx, cy, 4, P.k); disc(cv, cx, cy, 3, P.wood[2]); disc(cv, cx, cy, 2, P.metal[1]);
  for (let s = 0; s < 4; s++) { const t = a + s * Math.PI / 2; cv.set(cx + Math.round(Math.cos(t) * 2), cy + Math.round(Math.sin(t) * 2), P.wood[3]); }
  cv.set(cx, cy, P.k);
  const hx = cx + Math.round(Math.cos(a) * 4), hy = cy + Math.round(Math.sin(a) * 4);
  line(cv, cx, cy, hx, hy, P.wood[1]);
  fill(cv, hx - 1, hy - 1, 3, 3, P.k); cv.set(hx, hy, P.yellow[2]);
  chute(cv, x0 - 5, ay);
}
// A hydraulic press squashing a car: hazard stripes at its foot, a red beam on two pillars. Frames:
// ram up over a whole car, coming down, the car squashed, the ram going up again.
function crusher(cv, ax, ay, f, level) {
  const w = PRESS_WIDTHS[level], h = 26 + 4 * level, x0 = ax - w / 2, top = ay - h + 1;
  for (let y = ay - 4; y <= ay; y++) for (let x = x0; x < x0 + w; x++) {
    const edge = x === x0 || x === x0 + w - 1 || y === ay - 4 || y === ay;
    cv.set(x, y, edge ? P.k : (x + y) % 6 < 3 ? P.yellow[2] : P.k);
  }
  for (const px of [x0 + 1, x0 + w - 7]) { box(cv, px, top + 5, 6, h - 9, P.metal); for (let y = top + 8; y < ay - 5; y += 5) cv.set(px + 2, y, P.metal[3]); }
  box(cv, x0, top, w, 6, P.red);
  for (let x = x0 + 3; x < x0 + w - 2; x += 5) cv.set(x, top + 3, P.red[0]);
  // The car between the pillars, on the stripes.
  const floor = ay - 5, left = ax - 11, right = ax + 10;
  const squashed = f >= 2, carTop = squashed ? floor - 3 : floor - 9;
  if (!squashed) {
    box(cv, left, floor - 5, right - left + 1, 5, P.blue);
    const cl = left + 5, cr = right - 6;
    for (let y = floor - 9; y <= floor - 5; y++) for (let x = cl + (y === floor - 9 ? 1 : 0); x <= cr - (y === floor - 9 ? 1 : 0); x++) {
      const edge = y === floor - 9 || x === cl || x === cr || (y === floor - 8 && (x === cl + 1 || x === cr - 1));
      cv.set(x, y, edge ? P.k : y === floor - 5 ? P.blue[1] : (x - cl) % 7 === 0 ? P.blue[1] : P.pink[2]);
    }
    for (const wx of [left + 4, right - 4]) { disc(cv, wx, floor - 1, 2, P.k); cv.set(wx, floor - 1, P.metal[2]); }
    cv.set(right - 1, floor - 3, P.yellow[3]);
  } else {
    for (let y = carTop; y <= floor; y++) for (let x = left - 1; x <= right + 1; x++) {
      const edge = y === carTop || y === floor || x === left - 1 || x === right + 1;
      cv.set(x, y, edge ? P.k : (x * 3 + y) % 7 === 0 ? P.pink[2] : (x + y) % 5 === 0 ? P.blue[0] : P.blue[1]);
    }
    if (f === 2) for (const [sx, sy] of [[left - 3, floor - 4], [right + 3, floor - 4], [left - 2, floor - 6], [right + 2, floor - 7]]) cv.set(sx, sy, P.yellow[3]);
  }
  // The ram on its piston.
  const ramH = 4, ramTop = [top + 6, carTop - ramH - 4, carTop - ramH, Math.round((top + 6 + carTop - ramH) / 2)][f];
  for (let y = top + 6; y < ramTop; y++) { cv.set(ax - 2, y, P.k); cv.set(ax - 1, y, P.metal[3]); cv.set(ax, y, P.metal[2]); cv.set(ax + 1, y, P.k); }
  box(cv, left - 2, ramTop, right - left + 5, ramH, P.metal);
  chute(cv, x0 - 5, ay);
}
const pressSheet = () => grid('press', PRESS_CELL, PRESS_FOOT, PRESS_WIDTHS.length, 4, (cv, ax, ay, r, c) => (r === 0 ? press(cv, ax, ay, c) : crusher(cv, ax, ay, c, r)), PRESS_FOOT[1]);

// ---------------------------------------------------------------- fire, woodpile
// An oil drum with a fire in it: four frames of flicker.
const FIRE_CELL = [20, 32];
function fire(cv, ax, ay, f) {
  const w = 11, h = 13, x0 = ax - 5, top = ay - h + 1;
  box(cv, x0, top, w, h, P.red);
  for (const y of [top + 4, top + 9]) hline(cv, x0 + 1, x0 + w - 2, y, P.red[0]);
  rust(cv, x0 + 1, top + 1, w - 2, h - 2, 7);
  flames(cv, ax, top, 5, 12, f);
  hline(cv, x0, x0 + w - 1, top, P.k);
}
const fireSheet = () => grid('fire', FIRE_CELL, [10, 31], 1, 4, (cv, ax, ay, r, c) => fire(cv, ax, ay, c), 31);
// Logs stacked three, two, one, and a few planks leaning on them (the builders take them).
const WOODPILE_CELL = [32, 20];
function woodpile(cv, ax, ay) {
  for (let i = 0; i < 3; i++) beam(cv, ax + 6 + i * 2, ay - 1, ax + 10 + i * 2, ay - 12 + i, 1, [P.wood[1], P.wood[2]]);
  const logs = [[-7, 3], [0, 3], [7, 3], [-4, 9], [3, 9], [0, 15]];
  for (const [x, y] of logs) {
    disc(cv, ax + x - 2, ay - y, 3, P.k);
    disc(cv, ax + x - 2, ay - y, 2, P.wood[3]);
    cv.set(ax + x - 2, ay - y, P.wood[2]); cv.set(ax + x - 3, ay - y - 1, P.orange[3]);
  }
}
const woodpileSheet = () => grid('woodpile', WOODPILE_CELL, [13, 19], 1, 1, (cv, ax, ay) => woodpile(cv, ax, ay), 19);

// ---------------------------------------------------------------- trash-can bunks
// Trash cans lying on their sides, stacked three, two, one: some shut, some with a raccoon asleep
// in them. A ladder up the side and "Z z" rising from the top.
function canEnd(cv, cx, cy, sleeper) {
  disc(cv, cx, cy, 5, P.k);
  for (let y = -4; y <= 4; y++) for (let x = -4; x <= 4; x++) if (x * x + y * y <= 18.4) cv.set(cx + x, cy + y, x + y < -3 ? P.metal[3] : x + y > 3 ? P.metal[1] : P.metal[2]);
  for (let y = -3; y <= 3; y++) for (let x = -3; x <= 3; x++) if (x * x + y * y <= 10.8) cv.set(cx + x, cy + y, sleeper ? (y >= 2 ? P.yellow[0] : P.wood[0]) : x + y < 0 ? P.metal[2] : P.metal[1]);
  if (!sleeper) { hline(cv, cx - 1, cx + 1, cy, P.k); cv.set(cx - 2, cy - 2, P.metal[3]); return; }
  // A sleeping raccoon: ears, grey head, the dark mask with shut eyes, a white muzzle.
  cv.set(cx - 2, cy - 2, P.metal[1]); cv.set(cx + 2, cy - 2, P.metal[1]);
  for (let x = -2; x <= 2; x++) { cv.set(cx + x, cy - 1, P.metal[2]); cv.set(cx + x, cy, P.k); cv.set(cx + x, cy + 1, P.metal[2]); }
  cv.set(cx - 1, cy, P.metal[3]); cv.set(cx + 1, cy, P.metal[3]);
  cv.set(cx, cy + 2, P.eyeW); cv.set(cx, cy + 1, P.eyeW);
}
// `low`: more bunks stand on top (spec 06 §10): a plank deck on the top can and a post on the left
// carry them, the ladder goes up to the deck, and the "Z z" rise from the top bunks instead.
const BUNK_DECK = 32;
function bunks(cv, ax, ay, f, still, low) {
  const c = ax - 4;
  const cans = [[c - 11, 5, 0], [c, 5, 1], [c + 11, 5, 0], [c - 6, 15, 1], [c + 5, 15, 0], [c, 25, 1]];
  for (const [x, y, sleeper] of cans) canEnd(cv, x, ay - y, sleeper);
  // The ladder.
  const top = low ? ay - BUNK_DECK : ay - 28;
  for (let y = top; y <= ay; y++) { cv.set(c + 17, y, P.wood[2]); cv.set(c + 20, y, P.wood[1]); }
  for (let y = top + 2; y <= ay; y += 3) hline(cv, c + 18, c + 19, y, P.wood[3]);
  if (low) {
    for (let y = ay - BUNK_DECK + 2; y <= ay; y++) { cv.set(c - 18, y, P.wood[2]); cv.set(c - 17, y, P.wood[1]); }
    deck(cv, c - 19, c + 21, ay - BUNK_DECK);
    return;
  }
  if (!still) zzz(cv, c + 3, ay - 31, f);
}

// ---------------------------------------------------------------- the garage (workshop)
// Corrugated walls, a rusty roof, the roll-up door half open with welding sparks inside, a lit
// window, a crate and a stack of tyres.
function garage(cv, ax, ay, f, still) {
  const w = 50, h = 30, x0 = ax - 30, top = ay - h + 1;
  box(cv, x0, top, w, h, P.metal, { corr: true });
  rust(cv, x0 + 1, top + 1, w - 2, h - 2, 11);
  for (let y = top - 3; y <= top; y++) for (let x = x0 - 3; x <= x0 + w + 2; x++) {
    if (y === top - 3 && (x === x0 - 3 || rnd(x) < 0.15)) continue;
    const edge = y === top - 3 || y === top || x === x0 - 3 || x === x0 + w + 2;
    cv.set(x, y, edge ? P.k : bay(x, y) < 0.35 ? P.wood[1] : y === top - 2 ? P.red[2] : P.red[1]);
  }
  const dx = x0 + 5, dw = 24, dt = ay - 21;
  fill(cv, dx, dt, dw, ay - dt + 1, P.k);
  for (let y = dt + 1; y <= dt + 10; y++) hline(cv, dx + 1, dx + dw - 2, y, (y - dt) % 2 ? P.metal[3] : P.metal[2]);
  hline(cv, dx + 1, dx + dw - 2, dt + 11, P.metal[1]);
  // Inside: dark, the floor warm with the light of the work.
  for (let y = dt + 12; y <= ay - 1; y++) for (let x = dx + 1; x < dx + dw - 1; x++) cv.set(x, y, y === ay - 1 && bay(x, y) < 0.5 ? P.yellow[0] : P.ui[0]);
  // A workbench with a vice, and a car engine on it.
  hline(cv, dx + 3, dx + 12, ay - 5, P.wood[2]); vline(cv, dx + 4, ay - 4, ay - 1, P.wood[1]); vline(cv, dx + 11, ay - 4, ay - 1, P.wood[1]);
  fill(cv, dx + 6, ay - 8, 4, 3, P.metal[1]); cv.set(dx + 7, ay - 9, P.metal[2]);
  if (!still) {
    const sx = dx + 15, sy = ay - 6;
    const bursts = [
      [[0, 0, P.eyeW], [1, -1, P.yellow[3]], [-1, -1, P.yellow[3]], [2, -2, P.yellow[2]], [-2, 1, P.yellow[2]], [1, 1, P.yellow[3]]],
      [[0, 0, P.yellow[3]], [2, 0, P.yellow[2]], [-3, -1, P.yellow[1]], [3, 2, P.yellow[1]], [-1, 3, P.yellow[2]]],
      [[0, 0, P.eyeW], [0, -1, P.yellow[3]], [1, 0, P.yellow[3]], [-1, 0, P.yellow[3]], [0, 1, P.yellow[3]], [-3, -2, P.yellow[2]], [3, -3, P.yellow[2]], [2, 3, P.yellow[1]]],
      [[-4, 3, P.yellow[1]], [4, 4, P.yellow[1]], [1, 4, P.yellow[0]]],
    ];
    if (f !== 3) for (let y = -4; y <= 4; y++) for (let x = -4; x <= 4; x++) if (x * x + y * y < 17 && bay(sx + x, sy + y) < 0.3) cv.set(sx + x, sy + y, P.yellow[0]);
    for (const [x, y, c] of bursts[f]) cv.set(sx + x, sy + y, c);
  }
  lit(cv, x0 + 33, top + 6, 9, 6, { bar: true });
  box(cv, x0 + 34, ay - 10, 8, 8, P.wood);
  line(cv, x0 + 35, ay - 9, x0 + 40, ay - 4, P.wood[0]); line(cv, x0 + 40, ay - 9, x0 + 35, ay - 4, P.wood[0]);
  // Tyres lying flat, stacked.
  for (let i = 0; i < 4; i++) {
    const cy = ay - 1 - i * 3, cx = x0 + w + 6;
    for (let y = -2; y <= 1; y++) for (let x = -5; x <= 5; x++) {
      const out = (x / 5.5) ** 2 + ((y + 0.5) / 2) ** 2;
      if (out > 1) continue;
      cv.set(cx + x, cy + y, out > 0.3 || y === 1 ? (y < 0 ? P.ui[2] : P.ui[1]) : P.k);
    }
    hline(cv, cx - 4, cx + 4, cy + 1, P.k);
  }
}

// ---------------------------------------------------------------- the sorting table
// A conveyor belt on legs with junk on top (a cup, a can, a duck, a box) and three coloured bins
// below. The belt runs.
function sorting(cv, ax, ay, f) {
  const w = 40, x0 = ax - 20;
  for (const lx of [x0 + 2, x0 + w - 4]) { vline(cv, lx, ay - 9, ay, P.k); vline(cv, lx + 1, ay - 9, ay, P.metal[1]); }
  const bins = [P.red, P.blue, P.yellow];
  bins.forEach((ramp, i) => {
    const bx = x0 + 6 + i * 10;
    box(cv, bx, ay - 6, 9, 7, [ramp[0], ramp[1], ramp[2], ramp[2]]);
    hline(cv, bx + 1, bx + 7, ay - 5, P.k);
  });
  // The belt with rollers at both ends.
  fill(cv, x0, ay - 14, w, 5, P.k);
  for (let x = x0 + 1; x < x0 + w - 1; x++) { cv.set(x, ay - 13, (x - f) % 4 === 0 ? P.ui[1] : P.ui[3]); cv.set(x, ay - 11, P.metal[1]); }
  for (const rx of [x0 + 2, x0 + w - 3]) { cv.set(rx, ay - 12, P.metal[3]); cv.set(rx - 1 + (f % 2) * 2, ay - 11, P.metal[3]); }
  // Junk riding on it.
  const on = ay - 15;
  fill(cv, x0 + 4, on - 2, 3, 3, P.red[2]); cv.set(x0 + 7, on - 1, P.red[2]); hline(cv, x0 + 4, x0 + 6, on - 2, P.red[3]);
  fill(cv, x0 + 12, on - 3, 2, 4, P.teal[1]); cv.set(x0 + 12, on - 3, P.teal[2]);
  fill(cv, x0 + 19, on - 1, 4, 2, P.yellow[3]); fill(cv, x0 + 21, on - 3, 2, 2, P.yellow[3]); cv.set(x0 + 23, on - 2, P.orange[1]); cv.set(x0 + 21, on - 3, P.k);
  box(cv, x0 + 28, on - 3, 5, 4, P.wood);
}

// ---------------------------------------------------------------- the crooked factory
// Three blocks stacked a little askew (a corrugated hall with the door the golems come out of, a
// brown middle, a metal top), lit windows, a cog on the side and a red chimney.
function factory(cv, ax, ay, f, still) {
  const x0 = ax - 22, t0 = ay - 21, t1 = t0 - 13, t2 = t1 - 11;
  // The top block and the chimney.
  box(cv, x0 + 18, t2, 20, 12, P.metal);
  lit(cv, x0 + 21, t2 + 3, 5, 5); lit(cv, x0 + 28, t2 + 3, 5, 5);
  const cx = x0 + 32;
  for (let y = t2 - 15; y <= t2; y++) for (let x = cx; x < cx + 5; x++) {
    const edge = x === cx || x === cx + 4 || y === t2 - 15;
    cv.set(x, y, edge ? P.k : y === t2 - 11 || y === t2 - 10 ? P.eyeW : x === cx + 1 ? P.red[3] : P.red[2]);
  }
  hline(cv, cx - 1, cx + 5, t2 - 15, P.k); hline(cv, cx - 1, cx + 5, t2 - 14, P.red[1]); cv.set(cx - 1, t2 - 14, P.k); cv.set(cx + 5, t2 - 14, P.k);
  if (!still) smoke(cv, cx + 2, t2 - 16, f);
  // The middle block, pushed to the left.
  box(cv, x0 + 2, t1, 32, 14, P.wood);
  for (const x of [x0 + 6, x0 + 15, x0 + 24]) lit(cv, x, t1 + 4, 6, 5, { bar: true });
  // The hall.
  box(cv, x0, t0, 44, 22, P.metal, { corr: true });
  rust(cv, x0 + 1, t0 + 1, 42, 20, 21);
  for (const x of [x0 + 3, x0 + 35]) lit(cv, x, t0 + 4, 6, 5);
  box(cv, ax - 6, ay - 13, 12, 14, P.wood);
  vline(cv, ax, ay - 12, ay, P.k);
  for (let y = ay - 10; y < ay; y += 3) { cv.set(ax - 4, y, P.wood[1]); cv.set(ax + 3, y, P.wood[1]); }
  hline(cv, ax - 5, ax + 5, ay - 12, P.yellow[2]);
  gear(cv, x0 + 1, t1 + 6, 7, 8, (f * Math.PI) / 16);
}

// ---------------------------------------------------------------- the fridge tower (gremlin flats)
// Washing machines and fridges stacked askew, with lit windows and portholes, a ladder up the side
// and a flag waving on top.
const TOWER_UNITS = [['washer', WHITE, 13, 0], ['fridge', [P.blue[0], P.blue[1], P.blue[2], P.blue[2]], 15, 2], ['washer', P.orange, 12, -1], ['fridge', P.red, 14, 1], ['washer', WHITE, 12, -1]];
// One more level of the fridge tower (spec 06 §10): a fridge on top, with its piece of the ladder.
const FLOOR_UNITS = [['fridge', [P.green[1], P.green[2], P.green[3], P.green[3]], 15, 1]];
// `low`: something stands on top, so no antenna or flag (they move up to the new top).
function fridgeTower(cv, ax, ay, f, still, low, units = TOWER_UNITS) {
  let y = ay;
  let topX = ax;
  for (const [kind, ramp, h, shift] of units) {
    y -= h;
    const x0 = ax - 14 + shift;
    box(cv, x0, y, 24, h + 1, ramp);
    if (kind === 'washer') {
      hline(cv, x0 + 1, x0 + 22, y + 3, P.k);
      cv.set(x0 + 18, y + 2, P.red[2]); cv.set(x0 + 20, y + 2, P.green[3]);
      roundLit(cv, x0 + 11, y + 3 + Math.floor((h - 3) / 2), 3);
    } else {
      hline(cv, x0 + 1, x0 + 22, y + 5, P.k);
      vline(cv, x0 + 21, y + 2, y + 4, P.metal[3]); vline(cv, x0 + 21, y + 7, y + h - 3, P.metal[3]);
      lit(cv, x0 + 4, y + 7, 6, 5); lit(cv, x0 + 12, y + 7, 6, 5);
    }
    topX = x0;
  }
  // The ladder up the right side.
  for (let yy = y; yy <= ay; yy++) { cv.set(ax + 12, yy, P.metal[2]); cv.set(ax + 15, yy, P.metal[1]); }
  for (let yy = y + 1; yy <= ay; yy += 3) hline(cv, ax + 13, ax + 14, yy, P.metal[3]);
  if (low) return;
  // An antenna and the flag.
  line(cv, topX + 18, y - 1, topX + 20, y - 6, P.metal[2]); hline(cv, topX + 18, topX + 21, y - 5, P.metal[1]);
  const pole = topX + 5;
  vline(cv, pole, y - 11, y - 1, P.k);
  const wave = still ? 0 : f;
  for (let i = 0; i < 7; i++) {
    const dy = [0, 1, 1, 0][(i + wave) % 4] - 1;
    for (let j = 0; j < 4; j++) cv.set(pole + 1 + i, y - 11 + j + dy + 1, j === 0 || j === 3 || i === 6 ? P.red[1] : P.red[2]);
  }
}

// ---------------------------------------------------------------- the boiler furnace
// A red boiler with rivets, a gauge whose needle twitches, an open fire mouth and two pipes, one
// smoking.
function boiler(cv, ax, ay, f, still) {
  const w = 28, x0 = ax - 14, bottom = ay - 2, top = ay - 27;
  pipe(cv, ax - 9, top - 6, top + 2, false);
  pipe(cv, ax + 3, top - 12, top + 2, false);
  if (!still) smoke(cv, ax + 4, top - 13, f);
  for (let y = top; y <= bottom; y++) {
    const inset = [4, 2, 1, 1][y - top] ?? 0;
    for (let x = x0 + inset; x < x0 + w - inset; x++) {
      const edge = x === x0 + inset || x === x0 + w - inset - 1 || y === top || y === bottom;
      const t = (x - x0) / w;
      cv.set(x, y, edge ? P.k : t < 0.18 ? P.red[3] : t < 0.5 ? P.red[2] : t < 0.85 ? P.red[1] : P.red[0]);
    }
  }
  for (const ry of [top + 5, bottom - 2]) for (let x = x0 + 3; x < x0 + w - 2; x += 4) cv.set(x, ry, P.metal[2]);
  fill(cv, x0 + 2, ay - 1, w - 4, 2, P.k); hline(cv, x0 + 3, x0 + w - 4, ay - 1, P.metal[0]);
  // The gauge.
  const gx = ax + 7, gy = top + 9;
  disc(cv, gx, gy, 3, P.k); disc(cv, gx, gy, 2, P.eyeW);
  const a = -Math.PI / 2 + [0.5, 0.8, 0.6, 0.9][still ? 0 : f];
  cv.set(gx, gy, P.k); cv.set(gx + Math.round(Math.cos(a) * 2), gy + Math.round(Math.sin(a) * 2), P.red[1]);
  // The fire mouth, the fire inside.
  const mx = x0 + 4, my = bottom - 10;
  fill(cv, mx, my, 14, 9, P.k);
  const fire = new Canvas(cv.w, cv.h);
  flames(fire, mx + 7, my + 7, 6, 7, still ? 0 : f);
  for (let y = my + 1; y < my + 8; y++) for (let x = mx + 1; x < mx + 13; x++) cv.set(x, y, fire.get(x, y) || (y > my + 5 ? P.red[1] : P.red[0]));
  hline(cv, mx - 1, mx + 14, my - 1, P.metal[1]);
}

// ---------------------------------------------------------------- the water tower (era 2)
// An old boiler on two pipe legs with wooden braces, a wok for a roof and a weather vane that
// turns; a pipe down to a dripping tap, a puddle under it, and a ladder up the right side.
function waterTower(cv, ax, ay, f, still) {
  const legs = [P.metal[1], P.metal[2]], top = ay - 52;
  beam(cv, ax - 13, ay - 1, ax - 10, top, 1, legs);
  beam(cv, ax + 12, ay - 1, ax + 9, top, 1, legs);
  for (let i = 0; i < 3; i++) {
    const y0 = ay - 4 - i * 16, y1 = y0 - 14;
    line(cv, ax - 12 + i, y0, ax + 11 - i, y1, P.wood[1]);
    line(cv, ax + 11 - i, y0, ax - 12 + i, y1, P.wood[1]);
  }
  for (let y = top; y <= ay; y++) { cv.set(ax + 15, y, P.wood[2]); cv.set(ax + 18, y, P.wood[1]); }
  for (let y = top + 1; y <= ay; y += 3) hline(cv, ax + 16, ax + 17, y, P.wood[3]);
  hline(cv, ax - 15, ax + 18, top, P.k);
  hline(cv, ax - 15, ax + 18, top + 1, P.wood[2]);
  // The boiler: rounded at top and bottom, rivet bands, rust and a gauge.
  const tTop = top - 26, tBottom = top - 1, x0 = ax - 15, w = 30;
  for (let y = tTop; y <= tBottom; y++) {
    const inset = [3, 1][Math.min(y - tTop, tBottom - y)] ?? 0;
    for (let x = x0 + inset; x < x0 + w - inset; x++) {
      const edge = x === x0 + inset || x === x0 + w - inset - 1 || y === tTop || y === tBottom;
      const t = (x - x0) / w;
      cv.set(x, y, edge ? P.k : t < 0.15 ? P.teal[2] : t < 0.55 ? P.teal[1] : t < 0.85 ? P.teal[0] : P.ui[1]);
    }
  }
  rust(cv, x0 + 2, tTop + 2, w - 4, tBottom - tTop - 3, 23);
  for (const ry of [tTop + 5, tBottom - 4]) for (let x = x0 + 2; x < x0 + w - 2; x += 3) cv.set(x, ry, P.metal[3]);
  disc(cv, ax + 6, tTop + 13, 2, P.k); cv.set(ax + 6, tTop + 13, P.eyeW); cv.set(ax + 7, tTop + 12, P.red[2]);
  // The wok roof with its handle sticking out, and the weather vane.
  tri(cv, [ax - 17, tTop], [ax + 16, tTop], [ax, tTop - 9], P.metal[1], P.metal[0]);
  hline(cv, ax + 16, ax + 20, tTop - 2, P.wood[1]);
  vline(cv, ax, tTop - 15, tTop - 10, P.k);
  const vane = [[[-3, 0], [3, 0]], [[-2, -1], [2, 1]], [[0, -1], [0, 1]], [[-2, 1], [2, -1]]][still ? 0 : f];
  line(cv, ax + vane[0][0], tTop - 15 + vane[0][1], ax + vane[1][0], tTop - 15 + vane[1][1], P.metal[2]);
  cv.set(ax + vane[1][0], tTop - 15 + vane[1][1], P.red[2]);
  // The pipe down to the tap; a drop falls and the puddle glints.
  for (let y = top + 2; y <= ay - 18; y++) { cv.set(ax - 2, y, P.k); cv.set(ax - 1, y, P.metal[2]); cv.set(ax, y, P.k); }
  hline(cv, ax - 2, ax + 2, ay - 17, P.k); hline(cv, ax - 1, ax + 1, ay - 16, P.metal[2]); cv.set(ax + 1, ay - 15, P.k);
  if (!still) { const dy = ay - 13 + f * 3; cv.set(ax + 1, dy, P.blue[2]); cv.set(ax + 1, dy + 1, P.blue[1]); }
  hline(cv, ax - 3, ax + 5, ay, P.blue[0]); hline(cv, ax - 1, ax + 3, ay, P.blue[1]);
  if (!still && f % 2) cv.set(ax + 2, ay, P.blue[2]);
}

// ---------------------------------------------------------------- the crane (era 3)
// A yellow lattice tower with a long jib to the right and a short one to the left, a washing
// machine for its counterweight, a lit cab, a red lamp on top that blinks, and a fridge hanging
// from the hook that sways: the next level of the fridge tower.
function lattice(cv, x0, y0, x1, y1, along) {
  // Two chords and a zigzag between them, along x (`along`) or along y.
  const yel = [P.yellow[1], P.yellow[2]];
  if (along) {
    hline(cv, x0, x1, y0, P.k); hline(cv, x0, x1, y1, P.k);
    hline(cv, x0, x1, y0 + 1, yel[1]); hline(cv, x0, x1, y1 - 1, yel[0]);
    for (let x = x0, i = 0; x + 4 <= x1; x += 4, i++) line(cv, x, i % 2 ? y0 + 1 : y1 - 1, x + 4, i % 2 ? y1 - 1 : y0 + 1, yel[0]);
    return;
  }
  for (let y = y1, i = 0; y - 6 >= y0; y -= 6, i++) {
    line(cv, i % 2 ? x0 + 1 : x1 - 1, y, i % 2 ? x1 - 1 : x0 + 1, y - 6, yel[0]);
    hline(cv, x0 + 1, x1 - 1, y, yel[1]);
  }
  vline(cv, x0, y0, y1, P.k); vline(cv, x1, y0, y1, P.k);
  vline(cv, x0 + 1, y0, y1, yel[1]); vline(cv, x1 - 1, y0, y1, yel[0]);
}
function crane(cv, ax, ay, f, still) {
  const jib = ay - 146;
  box(cv, ax - 9, ay - 5, 18, 6, STONE);
  lattice(cv, ax - 5, jib + 5, ax + 4, ay - 6, false);
  // The mast over the jibs, and the ties from its tip to both ends.
  for (let y = jib - 14; y < jib; y++) { cv.set(ax - 1, y, P.k); cv.set(ax, y, P.yellow[2]); cv.set(ax + 1, y, P.k); }
  line(cv, ax + 1, jib - 13, ax + 60, jib - 1, P.metal[1]);
  line(cv, ax - 1, jib - 13, ax - 26, jib - 1, P.metal[1]);
  lattice(cv, ax - 28, jib, ax + 62, jib + 4, true);
  // The counterweight: a washing machine hanging under the short jib.
  box(cv, ax - 27, jib + 5, 10, 11, WHITE);
  roundLit(cv, ax - 22, jib + 11, 2);
  // The cab under the jib, lit.
  box(cv, ax + 5, jib + 5, 11, 10, P.metal);
  lit(cv, ax + 8, jib + 7, 6, 5);
  // The lamp on top blinks.
  cv.set(ax, jib - 15, still || f >= 2 ? P.red[1] : P.red[3]);
  cv.set(ax, jib - 16, still || f >= 2 ? P.red[0] : P.red[2]);
  // The trolley, the rope and the hook with a fridge, swaying.
  const tx = ax + 44, sway = still ? 0 : [0, 1, 0, -1][f], hookY = jib + 46;
  box(cv, tx - 3, jib + 5, 7, 3, P.metal);
  line(cv, tx, jib + 8, tx + sway, hookY - 3, P.k);
  sprite(cv, ['.kk.', 'kB.k', '.kk.'], tx + sway - 1, hookY - 3);
  line(cv, tx + sway, hookY, tx + sway - 5, hookY + 4, P.k);
  line(cv, tx + sway + 1, hookY, tx + sway + 6, hookY + 4, P.k);
  const fx = tx + sway - 6;
  box(cv, fx, hookY + 5, 13, 18, [P.purple[1], P.purple[2], P.purple[3], P.purple[3]]);
  hline(cv, fx + 1, fx + 11, hookY + 10, P.k);
  vline(cv, fx + 10, hookY + 7, hookY + 9, P.metal[3]); vline(cv, fx + 10, hookY + 12, hookY + 19, P.metal[3]);
}

// ---------------------------------------------------------------- the chimney stack (era 3)
// Oil drums stacked into a tall chimney, red and white at the top, iron rungs up its side and a
// stovepipe on top pouring out smoke.
function chimney(cv, ax, ay, f, still) {
  const drums = 9, dh = 10, w = 14, x0 = ax - 7;
  const RUST = [P.wood[0], P.wood[1], P.wood[2], P.wood[3]];
  for (let i = 0; i < drums; i++) {
    const y = ay - (i + 1) * dh + 1;
    const ramp = i >= drums - 3 ? (i % 2 ? WHITE : P.red) : i % 2 ? P.metal : RUST;
    box(cv, x0 + (i % 3 === 1 ? 1 : 0), y, w - 1, dh, ramp);
    hline(cv, x0 + 2, x0 + w - 3, y + 3, P.k);
    if (i < drums - 3) rust(cv, x0 + 1, y + 1, w - 3, dh - 2, 40 + i);
  }
  for (let y = ay - 4; y > ay - drums * dh; y -= 4) { cv.set(x0 + w, y, P.metal[2]); cv.set(x0 + w + 1, y, P.k); }
  const cap = ay - drums * dh + 1;
  pipe(cv, ax - 2, cap - 16, cap, false);
  if (!still) { smoke(cv, ax - 1, cap - 17, f); smoke(cv, ax + 1, cap - 20, (f + 2) % 4); }
}

// ---------------------------------------------------------------- the lift at the base
// A pallet hanging from a hook on two chains: the small lift up the side of the fridge tower. The
// pallet's top row (22) is the floor raccoons stand on.
function baseLift() {
  const cv = new Canvas(24, 26);
  sprite(cv, ['.kk.', 'kBDk', '.kB.'], 10, 0);
  line(cv, 10, 3, 1, 21, P.metal[1]);
  line(cv, 13, 3, 22, 21, P.metal[1]);
  sprite(cv, ['k' + 'tsttsttsttstttsttsttst' + 'k'], 0, 22);
  sprite(cv, ['k' + 'rqrrqrrrqrrqrrrqrrqrrr' + 'k'], 0, 23);
  sprite(cv, ['kBCCBCCBCCBCCBCCBCCBCCBk'], 0, 24);
  sprite(cv, ['k'.repeat(24)], 0, 25);
  return cv;
}
// The beam over the lift's two rails, with its pulley wheel; it lies on the rails' tops.
function baseLiftTop() {
  const cv = new Canvas(32, 12);
  for (let y = -4; y <= 4; y++) for (let x = -4; x <= 4; x++) {
    const r = Math.hypot(x, y);
    if (r > 4.4) continue;
    cv.set(16 + x, 4 + y, r > 3.4 ? P.k : r > 2.2 ? P.metal[2] : r > 1.2 ? P.k : P.metal[3]);
  }
  sprite(cv, ['k'.repeat(32)], 0, 8);
  sprite(cv, ['k' + 's'.repeat(30) + 'k'], 0, 9);
  sprite(cv, ['k' + 'r'.repeat(30) + 'k'], 0, 10);
  sprite(cv, ['k'.repeat(32)], 0, 11);
  return cv;
}

// ---------------------------------------------------------------- the fair
// A Ferris wheel made of a bike wheel, with tin-can gondolas that always hang straight down, on an
// A-frame; a ticket booth with a striped roof. Eight frames turn the wheel by one gondola.
const FAIR_FRAMES = 8;
function fair(cv, ax, ay, f) {
  const hx = ax - 6, hy = ay - 26, R = 20, turn = (f * Math.PI / 4) / FAIR_FRAMES;
  // The rim and its tyre.
  for (let y = -R - 2; y <= R + 2; y++) for (let x = -R - 2; x <= R + 2; x++) {
    const d = Math.hypot(x, y);
    if (d > R + 1.5 || d < R - 1.5) continue;
    cv.set(hx + x, hy + y, d > R + 0.5 ? P.k : d > R - 0.5 ? P.ui[2] : P.metal[2]);
  }
  for (let i = 0; i < 16; i++) {
    const a = turn + (i * Math.PI) / 8;
    line(cv, hx + Math.cos(a) * 2, hy + Math.sin(a) * 2, hx + Math.cos(a) * (R - 2), hy + Math.sin(a) * (R - 2), P.metal[1]);
  }
  // The A-frame.
  for (const s of [-1, 1]) { line(cv, hx + s * 13, ay, hx + s, hy, P.k); line(cv, hx + s * 12, ay, hx, hy + 1, P.wood[2]); }
  hline(cv, hx - 7, hx + 7, ay - 9, P.wood[1]);
  disc(cv, hx, hy, 2, P.k); cv.set(hx, hy, P.metal[3]);
  const cans = [P.red, P.blue, P.yellow, P.teal];
  for (let i = 0; i < 8; i++) {
    const a = turn + (i * Math.PI) / 4, px = Math.round(hx + Math.cos(a) * R), py = Math.round(hy + Math.sin(a) * R);
    const ramp = cans[i % 4];
    cv.set(px, py + 1, P.k);
    box(cv, px - 2, py + 2, 5, 4, [ramp[0], ramp[1], ramp[2], ramp[2]]);
    hline(cv, px - 2, px + 2, py + 2, P.metal[3]);
  }
  // The ticket booth.
  const bx = ax + 18;
  box(cv, bx, ay - 11, 11, 12, P.wood);
  lit(cv, bx + 2, ay - 9, 7, 4);
  for (let y = ay - 14; y <= ay - 12; y++) for (let x = bx - 1; x <= bx + 11; x++) cv.set(x, y, y === ay - 14 || y === ay - 12 && (x === bx - 1 || x === bx + 11) ? P.k : (x - bx) % 4 < 2 ? P.red[2] : P.orange[3]);
  cv.set(bx + 5, ay - 16, P.k); cv.set(bx + 5, ay - 15, P.k); cv.set(bx + 6, ay - 17, P.yellow[3]);
}

// ---------------------------------------------------------------- string lights (lanterns)
// A pole with a cross-arm and a string of coloured bulbs sagging to the next pole (one row per
// distance), or a pole alone at the end. Three frames: the bulbs blink in turn.
const LIGHT_SPANS = [176, 88];
const LIGHTS_CELL = [184, 30];
const LIGHTS_FOOT = [2, 29];
const BULBS = [P.red[2], P.yellow[3], P.teal[2], P.pink[2], P.green[3]];
function lights(cv, ax, ay, row, f) {
  for (let y = ay - 23; y <= ay; y++) { cv.set(ax, y, P.wood[2]); cv.set(ax + 1, y, P.wood[1]); }
  hline(cv, ax - 2, ax + 3, ay - 22, P.wood[1]);
  if (row >= LIGHT_SPANS.length) return;
  const span = LIGHT_SPANS[row], sag = span > 100 ? 9 : 5, y0 = ay - 21;
  const yAt = (x) => y0 + Math.round(sag * 4 * (x / span) * (1 - x / span));
  for (let x = 1; x < span; x++) cv.set(ax + x + 1, yAt(x), P.k);
  for (let i = 0, x = 5; x < span - 2; i++, x += 7) {
    const on = (i + f) % 3 !== 0, c = BULBS[i % BULBS.length];
    const y = yAt(x) + 1;
    cv.set(ax + x + 1, y, on ? c : P.down[P.down[c]] || P.k);
    cv.set(ax + x + 1, y + 1, on ? (P.up[c] === c ? c : P.up[c]) : P.down[c]);
  }
}
const lightsSheet = () => grid('lights', LIGHTS_CELL, LIGHTS_FOOT, LIGHT_SPANS.length + 1, 3, lights, LIGHTS_FOOT[1]);

// ---------------------------------------------------------------- the trophy museum
// White columns under a stone roof, a "MUSEUM" sign, lit windows and doorway, a diamond on top that
// twinkles. The finds stand on pedestals in front of it (below).
const MUSEUM_CELL = [52, 48];
const LETTERS = {
  M: ['#.#', '###', '#.#', '#.#', '#.#'], U: ['#.#', '#.#', '#.#', '#.#', '###'],
  S: ['###', '#..', '###', '..#', '###'], E: ['###', '#..', '##.', '#..', '###'],
};
function museum(cv, ax, ay, f) {
  const w = 44, x0 = ax - 22;
  box(cv, x0 - 2, ay - 2, w + 4, 3, STONE);
  box(cv, x0, ay - 26, w, 25, [P.ui[1], P.ui[2], P.ui[3], P.ui[3]]);
  // Lit windows between the columns, the lit doorway in the middle.
  for (const x of [x0 + 6, x0 + 31]) lit(cv, x, ay - 16, 7, 9, { bar: true });
  lit(cv, ax - 4, ay - 15, 8, 13);
  for (const x of [x0 + 2, x0 + 15, x0 + 26, x0 + 39]) {
    for (let y = ay - 19; y <= ay - 3; y++) { cv.set(x, y, P.k); cv.set(x + 1, y, P.eyeW); cv.set(x + 2, y, P.metal[2]); cv.set(x + 3, y, P.k); }
    hline(cv, x - 1, x + 4, ay - 20, P.metal[3]); hline(cv, x - 1, x + 4, ay - 3, P.metal[2]);
  }
  // The sign.
  fill(cv, x0 + 1, ay - 26, w - 2, 7, P.wood[0]);
  let lx = ax - 11;
  for (const ch of 'MUSEUM') { LETTERS[ch].forEach((row, y) => [...row].forEach((c, x) => { if (c === '#') cv.set(lx + x, ay - 25 + y, P.yellow[2]); })); lx += 4; }
  // The roof.
  tri(cv, [x0 - 3, ay - 27], [x0 + w + 2, ay - 27], [ax, ay - 37], P.metal[2], P.metal[1]);
  hline(cv, x0 - 3, x0 + w + 2, ay - 27, P.k);
  // The diamond on the roof.
  const dy = ay - 41;
  const gem = ['..k..', '.kgk.', 'kghik', '.khk.', '..k..'];
  const code = { k: P.k, g: P.gem[1], h: P.gem[0], i: P.gem[2] };
  gem.forEach((row, y) => [...row].forEach((c, x) => { if (c !== '.') cv.set(ax - 2 + x, dy + y, code[c]); }));
  const twinkle = [[], [[0, -3], [0, 3]], [[0, -3], [0, -4], [-3, 0], [3, 0], [0, 3]], [[1, -3]]][f];
  for (const [x, y] of twinkle) cv.set(ax + x, dy + 2 + y, P.eyeW);
}
const museumSheet = () => grid('museum', MUSEUM_CELL, [26, 47], 1, 4, (cv, ax, ay, r, c) => museum(cv, ax, ay, c), 47);

// The pedestals: row 0 one find, row 1 a pair; two frames each of the candles beside them
// flickering. Row 2: one to six flowers the crew brought, lying at the foot.
const PEDESTAL_CELL = [32, 22];
const PEDESTAL_FOOT = [16, 21];
const PEDESTAL_TOPS = [11, 15];
function pedestal(cv, ax, ay, pair, f) {
  const half = pair ? 9 : 6, h = PEDESTAL_TOPS[pair ? 1 : 0];
  box(cv, ax - half - 1, ay - 1, half * 2 + 3, 2, STONE);
  box(cv, ax - half, ay - h + 3, half * 2 + 1, h - 4, STONE);
  box(cv, ax - half - 1, ay - h + 1, half * 2 + 3, 3, [P.metal[1], P.metal[3], P.eyeW, P.eyeW]);
  for (const s of [-1, 1]) {
    const cx = ax + s * (half + 5);
    vline(cv, cx, ay - 3, ay, P.metal[1]); hline(cv, cx - 1, cx + 1, ay, P.metal[1]);
    vline(cv, cx, ay - 6, ay - 4, P.orange[3]);
    const flick = (f + (s > 0 ? 1 : 0)) % 2;
    cv.set(cx, ay - 7, P.yellow[3]); cv.set(cx + (flick ? 1 : 0), ay - 8, P.yellow[2]);
    if (!flick) cv.set(cx, ay - 9, P.yellow[1]);
  }
}
const FLOWERS = [P.pink[2], P.yellow[3], P.teal[2], P.orange[2], P.purple[2], P.red[2]];
function flowers(cv, ax, ay, count) {
  for (let i = 0; i < count; i++) {
    const x = ax - 11 + i * 4 + (i % 2), top = ay - 2 - (i % 2);
    vline(cv, x, top, ay, P.green[2]);
    cv.set(x, top - 1, FLOWERS[i]); cv.set(x - 1, top, FLOWERS[i]); cv.set(x + 1, top, FLOWERS[i]); cv.set(x, top, P.yellow[3]);
  }
}
// Row 3: the stone wall the back row of statues stands on, one cell wide per statue so the pieces
// line up: the middle piece, the left end, the right end. Dark, so the statues in front stand out.
const TERRACE_HIGH = 20;
function terrace(cv, ax, ay, end) {
  const x0 = ax - 16, x1 = ax + 15, top = ay - TERRACE_HIGH + 1;
  hline(cv, x0, x1, top, P.k);
  hline(cv, x0, x1, top + 1, P.metal[2]);
  hline(cv, x0, x1, top + 2, P.metal[1]);
  // Courses of stone blocks three pixels high with a mortar line under each, the joints of every
  // other course half a block along.
  for (let y = top + 3; y < ay; y++) {
    const course = Math.floor((y - top - 3) / 4), inCourse = (y - top - 3) % 4;
    for (let x = x0; x <= x1; x++) {
      const joint = (x - x0 + (course % 2) * 4) % 8 === 0;
      cv.set(x, y, inCourse === 3 || joint ? P.ui[1] : inCourse === 0 ? P.metal[0] : P.ui[2]);
    }
  }
  hline(cv, x0, x1, ay, P.k);
  if (end < 0) vline(cv, x0, top, ay, P.k);
  if (end > 0) vline(cv, x1, top, ay, P.k);
}
const pedestalSheet = () => grid('pedestal', PEDESTAL_CELL, PEDESTAL_FOOT, 4, 6, (cv, ax, ay, r, c) => {
  if (r < 2) { if (c < 2) pedestal(cv, ax, ay, r === 1, c); return; }
  if (r === 3) { if (c < 3) terrace(cv, ax, ay, [0, -1, 1][c]); return; }
  flowers(cv, ax, ay, c + 1);
});

// ---------------------------------------------------------------- the diamonds
// The diamonds that pop out of the press: four frames of one spinning.
const DIAMOND_CELL = [11, 9];
function diamond(cv, ax, ay, f) {
  const half = [4, 3, 1, 3][f];
  for (let y = -4; y <= 4; y++) {
    const wdt = Math.round(half * (1 - Math.abs(y) / 4.5));
    for (let x = -wdt - 1; x <= wdt + 1; x++) {
      const edge = Math.abs(x) === wdt + 1 || Math.abs(y) === 4;
      cv.set(ax + x, ay + y, edge ? P.k : f === 2 ? P.teal[2] : (x < 0) === (f !== 3) ? P.teal[2] : P.teal[1]);
    }
  }
  if (f !== 2) cv.set(ax + (f === 3 ? 1 : -1), ay - 2, P.eyeW);
}
const diamondSheet = () => grid('diamond', DIAMOND_CELL, [5, 4], 1, 4, (cv, ax, ay, r, c) => diamond(cv, ax, ay, c));

// ---------------------------------------------------------------- the sheets
// Buildings put up by the builders: [cell, frames, draw]. Mirrored in `PixelArt.BUILDINGS`.
const BUILDINGS = {
  den: [[56, 60], 4, (cv, x, y, f, s) => den(cv, x, y, f, s, false)],
  den_small: [[44, 48], 4, (cv, x, y, f, s) => den(cv, x, y, f, s, true)],
  den_small_low: [[44, 48], 1, (cv, x, y, f, s) => den(cv, x, y, f, s, true, true)],
  bunks: [[52, 58], 4, bunks],
  bunks_low: [[52, 58], 1, (cv, x, y, f, s) => bunks(cv, x, y, f, s, true)],
  garage: [[72, 38], 4, garage],
  sorting: [[48, 24], 4, sorting],
  factory: [[64, 84], 4, factory],
  fridge_tower: [[40, 82], 4, fridgeTower],
  fridge_tower_low: [[40, 82], 1, (cv, x, y, f, s) => fridgeTower(cv, x, y, f, s, true)],
  fridge_floor: [[40, 30], 4, (cv, x, y, f, s) => fridgeTower(cv, x, y, f, s, false, FLOOR_UNITS)],
  fridge_floor_low: [[40, 30], 1, (cv, x, y, f, s) => fridgeTower(cv, x, y, f, s, true, FLOOR_UNITS)],
  water_tower: [[52, 100], 4, waterTower],
  crane: [[148, 170], 4, crane],
  chimney: [[36, 140], 4, chimney],
  boiler: [[44, 66], 4, boiler],
  fair: [[72, 54], FAIR_FRAMES, fair],
};
const sheets = {
  press: pressSheet, fire: fireSheet, woodpile: woodpileSheet, lights: lightsSheet, museum: museumSheet,
  pedestal: pedestalSheet, diamond: diamondSheet, baselift: baseLift, baselift_top: baseLiftTop,
};
for (const [name, [size, frames, draw]] of Object.entries(BUILDINGS)) sheets[name] = () => buildingSheet(name, size, frames, draw);

module.exports = { sheets };
