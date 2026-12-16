// The raccoon crew (spec 05 §4 and §7): hauler, smasher with each of its four tools, builder and
// daredevil, each with every animation the game plays. Faces look at the player; the gear colour
// tells the kinds apart.
'use strict';
const { P, Canvas, bay, sprite, rot, disc, beam, ell, tri, recolour } = require('./pixels');

// ---------------------------------------------------------------- tools and things in the paws
// Swung tools stand with the head on top (wound up); a quarter turn points the head forwards (the hit)
// and two turns rest it on the ground.
const MALLET = ['kkkkkkk', 'kDDDDCk', 'kDCCCBk', 'kCBBBAk', 'kkkrkkk', '...kr..', '...kr..', '...kr..', '...kr..', '...kk..'];
const BIG_MALLET = [
  'kkkkkkkkk', 'kOOOOOONk', 'kONNNNNMk', 'kNNNNNMMk', 'kNMMMMMMk', 'kkkkrkkkk',
  '....kr...', '....kr...', '....kr...', '....kr...', '....kr...', '....kr...', '....kk...',
];
const PICKAXE = [
  '..kkkkkkk..', '.k4443332k.', 'k43kkrkk32k', 'k3k.kr..k2k', 'kk..kr...kk',
  '....kr.....', '....kr.....', '....kr.....', '....kr.....', '....kr.....', '....kk.....',
];
// Pointing forwards; held at its handle (left).
const DRILL = [
  'kkkkkk....................',
  'kLLLLkkkkkk...............',
  'kLLKLkDDDDCkkkk...........',
  'kLKKKkCDDCCCCBCCkkk.......',
  'kKKKKkCCCBCCBCBBBBBkkkk...',
  'kKJJKkBCBBBABBAAAAkkk.....',
  'kJJJJkBBABAAAkkkkk........',
  'kkkkkkkkkkkkk.............',
];
const HAMMER = ['kkkkk..', 'kDCCBk.', 'kBkkkk.', '..kr...', '..ks...', '..ks...', '..kk...'];
const PLANK = ['kkkkkkkkkkkkkkkk', 'ktttsttttsttttsk', 'ksssrssssrssssrk', 'kkkkkkkkkkkkkkkk'];
// Sparks where a tool strikes, two pictures that take turns; a dizzy star.
const SPARK = [
  ['...H...', '...G...', '.G.H.G.', 'HGHwHGH', '.G.H.G.', '...G...', '...H...'],
  ['H.....H', '.G...G.', '..GHG..', '..HwH..', '..GHG..', '.G...G.', 'H.....H'],
];
const STAR = ['.H.', 'HwH', '.H.'];

// ---------------------------------------------------------------- the raccoon
// The head, facing the player (turned a little towards dir). o: blink, dizzy, shout.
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
    if (o.dizzy) {
      // Crossed-out eyes, light on the dark mask.
      for (const d of [-1, 0, 1]) { cv.set(front + d, ey + 1 + d, P.eyeW); cv.set(front - d, ey + 1 + d, P.eyeW); }
      continue;
    }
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
  if (o.shout) { cv.set(nx, ny + 2, P.mouth); cv.set(nx, ny + 3, P.k); cv.set(nx - 1, ny + 3, P.red[1]); cv.set(nx + 1, ny + 3, P.k); }
  for (const e of [-1, 1]) cv.set(Math.round(fcx + e * 4.6 * u), Math.round(hy + 1.2 * u), P.blush);
  return hy - 5.5 * u;
}
function paw(cv, fur, x, y, s) { ell(cv, [P.k, fur[0], fur[1], fur[1]], x, y, 1.4 * Math.max(1, s * 0.8), 1.2 * Math.max(1, s * 0.8)); }
// Every arm has a normal length (spec 08 §7, D5): a paw is never more than ARM pixels from its
// shoulder. A hanging arm is 5 or 6; raised, out or pointing it may stretch a little, never more.
// Paws up go out beside the head, not over it, so they never cover the face.
const ARM = 8.5;
function reach(who, x0, y0, x1, y1, most) {
  const long = Math.hypot(x1 - x0, y1 - y0);
  if (long > most + 0.01) throw new Error(`${who}: an arm of ${long.toFixed(1)} pixels, longer than ${most}`);
}
function arm(cv, fur, x0, y0, x1, y1, s) {
  reach('raccoon', x0, y0, x1, y1, ARM * s);
  beam(cv, x0, y0, x1, y1, Math.max(2, Math.round(1.8 * s)), [fur[1], fur[2]]);
  paw(cv, fur, x1, y1, s);
}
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

// The ringed tail: a curve from p0 (at the body) bent towards c, its tip at p1.
function tail(cv, fur, p0, c, p1, s) {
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
}

// A raccoon standing on `bottom`, facing right. o:
//   gear (ramp), step (feet apart), feet ([far, near]: each [x from the middle, lift], walking),
//   bob (body up < 0), tail (its tip lower > 0), swing (the hanging paw forwards), face (0: looking
//   straight at the player), sx/sy (body squash), blink, dizzy, shout,
//   drop/lean (head lower / forwards), sit (sitting on the ground, feet forwards),
//   pose: 'down' (front arm hanging), 'tool' (front paw forwards: reach, pull), 'raise' (front paw up),
//         'up' (both paws up beside the head: high), 'carry' (both paws in front, `low` lower), 'push'
//         (both arms forwards: reach), 'spread' (arms out to the sides: high), 'wave' (front paw at
//         `hand`, from its shoulder), 'dance' (one paw up: side -1 back, 1 front), 'front' (both
//         paws together before the belly, seen from the front).
// Returns where the head, its top and the front paw are.
function raccoon(cv, cx, bottom, o = {}) {
  const s = 1, dir = 1, fur = P.metal, step = o.step || 0;
  const bob = o.bob || 0;
  tail(cv, fur, [cx - dir * 3 * s, bottom - 4 * s], [cx - dir * 13 * s, bottom - 2 * s + (o.tail || 0)], [cx - dir * 10 * s, bottom - 14 * s + (o.tail || 0)], s);
  // Feet and body.
  const pawR = [P.k, fur[0], fur[1], fur[1]];
  // Sitting squashes the body onto the ground.
  const sy = o.sit ? 0.85 : o.sy || 1, sx = o.sx || 1;
  if (o.feet) {
    // Walking: the far foot a shade darker, under the near one.
    const [[fx, fu], [nx, nu]] = o.feet;
    ell(cv, [P.k, fur[0], fur[0], fur[0]], cx + (fx - 1) * s, bottom - 0.6 * s - fu, 2 * s, 1.2 * s);
    ell(cv, pawR, cx + (nx + 1) * s, bottom - 0.6 * s - nu, 2 * s, 1.2 * s);
  } else if (!o.sit) {
    ell(cv, pawR, cx - 2.2 * s + step, bottom - 0.6 * s, 2 * s, 1.2 * s);
    ell(cv, pawR, cx + 2.4 * s - step, bottom - 0.6 * s, 2 * s, 1.2 * s);
  }
  const bcy = bottom - 5.6 * s * sy + bob, inB = ell(cv, fur, cx, bcy, 4.8 * s * sx, 5.4 * s * sy);
  const box = [cx - 7 * s, bcy - 7 * s, cx + 7 * s, bottom];
  if (o.gear) {
    recolour(cv, ...box, (x, y) => inB(x, y) && y >= bcy - 1.4 * s, fur, o.gear.slice(0, 3));
    for (const gx of [-2, 2]) for (let y = bcy - 5 * s; y < bcy - 2.6 * s; y++) if (inB(cx + gx * s, y)) cv.set(cx + gx * s, y, o.gear[1]);
  }
  if (o.sit) {
    // Sitting: the feet stick out in front.
    ell(cv, pawR, cx + 3 * s, bottom - 0.8 * s, 2 * s, 1.2 * s);
    ell(cv, pawR, cx + 7 * s, bottom - 0.8 * s, 2 * s, 1.2 * s);
  }
  const sh = [cx + dir * 2.5 * s * sx, bcy - 3 * s * sy], shB = [cx - dir * 3 * s * sx, bcy - 3 * s * sy];
  const face = o.face ?? dir;
  const hx = cx + face * (1.2 + (o.lean || 0)) * s, hy = bottom - 15.5 * s + bob + (o.drop || 0) + (o.sit ? 2 : 0) + (sy - 1) * 6;
  let hand = null;
  const top = head(cv, Math.round(hx), Math.round(hy), s, face, fur, o);
  const r = { hx: Math.round(hx), hy: Math.round(hy), top, hand, bcy, bottom };
  // The gear on the head (helmet, bandana, goggles) goes under the paws.
  if (o.dress) o.dress(cv, r);
  // A paw up beside the head, `high` higher (at most 1), on the back (-1) or front (1) side.
  const up = (side, high) => {
    const [x, y] = side < 0 ? shB : sh;
    arm(cv, fur, x, y, x + side * (side < 0 ? 5.5 : 6.5) * s, y - (4 + high) * s, s);
  };
  if (o.pose === 'up') {
    up(-1, o.high || 0); up(1, o.high || 0);
  } else if (o.pose === 'dance') {
    const low = [hx - o.side * 7 * s, bcy + 0.5 * s];
    up(o.side, 0);
    arm(cv, fur, ...(o.side < 0 ? sh : shB), ...low, s);
  } else if (o.pose === 'front') {
    hand = [cx, Math.round(bcy + 1 * s)];
    arm(cv, fur, cx - 3.5 * s, bcy - 3 * s, cx - 2 * s, hand[1], s);
    arm(cv, fur, cx + 3.5 * s, bcy - 3 * s, cx + 2 * s, hand[1], s);
  } else if (o.pose === 'carry') {
    const bx = cx + dir * 4 * s, by = bcy - 0.5 * s + (o.low || 0);
    paw(cv, fur, bx - 4.5 * s, by, s); paw(cv, fur, bx + 4.5 * s, by, s);
    hand = [bx, by];
  } else if (o.pose === 'push') {
    hand = [cx + dir * 8 * s, bcy - 1 * s + (o.reach || 0)];
    // The far shoulder turns forwards with the push.
    arm(cv, fur, cx + dir * 1.5 * s, shB[1], hand[0] - 1, hand[1] + 1, s);
    arm(cv, fur, ...sh, ...hand, s);
  } else if (o.pose === 'spread') {
    const high = o.high || 0;
    arm(cv, fur, ...shB, shB[0] - 6 * s, shB[1] - (2 + high) * s, s);
    arm(cv, fur, ...sh, sh[0] + 7 * s, sh[1] - (2 + high) * s, s);
  } else if (o.pose === 'tool') {
    hand = [cx + dir * 7 * s + (o.pull || 0), bcy - 1 * s + (o.reach || 0)];
    arm(cv, fur, ...sh, ...hand, s);
  } else if (o.pose === 'raise') {
    hand = [cx + dir * 6 * s, bcy - 9 * s];
    arm(cv, fur, ...sh, ...hand, s);
  } else if (o.pose === 'wave') {
    hand = [sh[0] + o.hand[0] * s, sh[1] + o.hand[1] * s];
    arm(cv, fur, ...sh, ...hand, s);
  } else arm(cv, fur, ...sh, cx + dir * (4.5 + (o.swing || 0)) * s, bcy + 1.5 * s, s);
  r.hand = hand;
  return r;
}

// A raccoon on a ladder, seen from behind: paws on the rungs above, feet on the rungs below, the
// tail hanging to one side. `side` -1: the left paw is up (and the right foot), 1: the right one, 0:
// both halfway. `bob` lifts the body.
function climber(cv, cx, bottom, o = {}) {
  const s = 1, fur = P.metal, side = o.side || 0, bob = o.bob || 0;
  const pawR = [P.k, fur[0], fur[1], fur[1]];
  tail(cv, fur, [cx + 2 * s, bottom - 4 * s + bob], [cx + 9 * s, bottom - 3 * s + bob], [cx + 8 * s - side, bottom - 1 * s + bob], s);
  // The feet on the rungs: one up, one down.
  for (const e of [-1, 1]) ell(cv, pawR, cx + e * 2.6 * s, bottom - 0.6 * s - (e === -side ? 3 : side === 0 ? 1.5 : 0), 1.8 * s, 1.2 * s);
  const bcy = bottom - 6 * s + bob, inB = ell(cv, fur, cx, bcy, 4.8 * s, 5.4 * s);
  if (o.gear) {
    // The vest from behind: the gear colour all over the back below the shoulders.
    recolour(cv, cx - 7, bcy - 7, cx + 7, bottom, (x, y) => inB(x, y) && y >= bcy - 2.4 * s, fur, o.gear.slice(0, 3));
  }
  const hx = cx, hy = bottom - 15.5 * s + bob;
  // The arms reach up beside the head to the rungs, behind it; the paws show over its edge.
  const paws = [-1, 1].map((e) => [cx + e * 8.5 * s, hy + (e === side ? -2 : side === 0 ? 0 : 2.5) * s]);
  [-1, 1].forEach((e, i) => {
    const x0 = cx + e * 4 * s, y0 = bcy - 4.5 * s;
    reach('climbing raccoon', x0, y0, ...paws[i], ARM * s);
    beam(cv, x0, y0, paws[i][0], paws[i][1] + 1, Math.max(2, Math.round(1.8 * s)), [fur[1], fur[2]]);
  });
  // The back of the head: ears, round fur, a lighter crown.
  const u = s * 1.2;
  tri(cv, [hx - 6.2 * u, hy - 1.5 * u], [hx - 1.8 * u, hy - 4.6 * u], [hx - 5.6 * u, hy - 9 * u], fur[1], fur[0]);
  tri(cv, [hx + 6.2 * u, hy - 1.5 * u], [hx + 1.8 * u, hy - 4.6 * u], [hx + 5.6 * u, hy - 9 * u], fur[1], fur[0]);
  const inH = ell(cv, fur, hx, hy, 6.8 * u, 5.5 * u);
  for (let y = Math.floor(hy - 6 * u); y <= hy + 6 * u; y++) for (let x = Math.floor(hx - 7 * u); x <= hx + 7 * u; x++) {
    if (!inH(x, y) || cv.get(x, y) === P.k) continue;
    const fy = (y - hy) / u;
    // The dark band of the mask wraps round to the back, under the ears.
    if (fy > -1.2 && fy < 0.6) cv.set(x, y, fur[0]);
    else if (fy > 3) cv.set(x, y, fur[1]);
  }
  const r = { hx: Math.round(hx), hy: Math.round(hy), top: hy - 5.5 * u, hand: null, bcy, bottom, back: true };
  if (o.dress) o.dress(cv, r);
  for (const [x, y] of paws) paw(cv, fur, x, y, s);
  return r;
}

// ---------------------------------------------------------------- the kinds
// How a swung tool is held in each phase: 'up' wound up over the head, 'hit' pointing forwards,
// 'rest' standing on its head next to the feet, 'hold' carried forwards (walking, standing).
function swung(rows) {
  const w = rows[0].length, h = rows.length, mid = Math.floor(w / 2);
  return (cv, r, phase) => {
    if (!r.hand) return;
    const [x, y] = r.hand;
    if (phase === 'up') sprite(cv, rows, x - mid, y - h + 1);
    else if (phase === 'rest') sprite(cv, rot(rows, 2), x + 1 - (w - 1 - mid), r.bottom - h + 1);
    else sprite(cv, rot(rows, 1), x - 1, y - (w - 1 - mid));
  };
}
// Where the struck end of a held tool is, for the sparks.
function tip(rows, r) { return [r.hand[0] + rows.length - 2, r.hand[1]]; }
const SMASHER_DRESS = (cv, r) => helmet(cv, r.hx, Math.round(r.top - 2), 6, P.yellow);
function smasher(rows) {
  return { gear: P.teal, dress: SMASHER_DRESS, hold: swung(rows), tip: (r) => tip(rows, r) };
}

const KINDS = {
  hauler: { gear: P.orange, dress() {} },
  smasher: smasher(MALLET),
  smasher_big_mallet: smasher(BIG_MALLET),
  smasher_pickaxe: smasher(PICKAXE),
  smasher_drill: {
    gear: P.teal,
    dress: SMASHER_DRESS,
    drill: true,
    hold(cv, r) { if (r.hand) sprite(cv, DRILL, r.hand[0] - 2, r.hand[1] - 4); },
    tip: (r) => [r.hand[0] + 21, r.hand[1]],
  },
  builder: {
    gear: P.pink,
    dress(cv, r) {
      // A hot-pink bandana with its knot flying out behind.
      const by = Math.round(r.hy - 3.2);
      for (let x = -6; x <= 5; x++) { const c = cv.get(r.hx + x, by); if (c && c !== P.k) { cv.set(r.hx + x, by, P.pink[1]); cv.set(r.hx + x, by - 1, x < 0 ? P.pink[2] : P.pink[1]); } }
      for (const [x, y] of [[-7, 0], [-8, 1], [-9, 0], [-8, 2], [-9, 3]]) cv.set(r.hx + x, by + y, P.pink[1]);
    },
    hold: swung(HAMMER),
    tip: (r) => tip(HAMMER, r),
    plank: true,
  },
  daredevil: {
    gear: P.red,
    dress(cv, r) {
      // Blue goggles on a strap.
      const gy = Math.round(r.hy - 3);
      for (let x = -5; x <= 5; x++) cv.set(r.hx + x, gy, P.k);
      if (r.back) return;
      for (const gx of [r.hx - 1, r.hx + 3]) { disc(cv, gx, gy, 2, P.k); disc(cv, gx, gy, 1, P.blue[1]); cv.set(gx - 1, gy - 1, P.blue[2]); }
    },
  },
};

// ---------------------------------------------------------------- the animations
// Each animation and its frames, in the order of the sheet's rows (and of `PixelArt.Anim`).
const ANIMS = {
  walk: 8, // a stride: each foot down in front, back along the ground, up and forwards again
  work: 4, // wind up, hit, hit (the other sparks; the drill shakes), rest
  idle: 2, // eyes open, blink
  carry: 8, // walking with both paws in front (a hauler's load, a builder's plank)
  push: 8, // walking, pushing a cart
  drop: 2, // a hauler tips its load into the press: up, in
  bonk: 5, // flying, landing squashed, seeing stars (two), getting up
  cheer: 2, // paws up, higher
  sit: 2, // sitting, blinking
  wave: 2, // paw out, paw up
  bow: 2, // a little, deep
  dance: 2, // one paw up, the other
  fly: 2, // arms out, flapping
  turn: 1, // looking straight at the player, between walking one way and the other
  start: 1, // pushing off, leaning in
  stop: 1, // braking, leaning back
  climb: 4, // on a ladder from behind: left paw up, halfway, right paw up, halfway
  set: 2, // putting a load down at a belt or a lift stop: low, coming up
  ride: 2, // on a lift holding the rail, a bump
};
// The walk (spec 06 §10). A foot on the ground moves back 2 pixels a picture, as far as the raccoon
// moves forwards (`Gremlin.STRIDE` is 8 pictures of 2 art pixels), so it never slides; then it
// lifts and swings forwards again. The other foot is half a stride behind. Each is [x, lift].
const STRIDE_PICTURES = 8;
function foot(g) {
  g = ((g % STRIDE_PICTURES) + STRIDE_PICTURES) % STRIDE_PICTURES;
  return g < 4 ? [4 - 2 * g, 0] : [[-4, 1], [-1, 2], [2, 2], [4, 1]][g - 4];
}
// The body is up a pixel while a foot passes under it; the tail swings once a stride.
const BOB = [0, -1, -1, 0, 0, -1, -1, 0];
const TAIL = [0, 1, 2, 1, 0, -1, -2, -1];

// The picture of one frame, drawn on `cv` with the feet at (cx, bottom).
function raccoonFrame(cv, kind, anim, f, cx, bottom) {
  const k = KINDS[kind];
  const walking = { feet: [foot(f), foot(f + 4)], bob: BOB[f % 8], tail: TAIL[f % 8], swing: -foot(f + 4)[0] / 2 };
  let o = { gear: k.gear }, phase = null, spark = -1, plank = false;
  const holding = k.hold ? (k.drill ? { pose: 'tool', pull: 0 } : { pose: 'tool', reach: 2 }) : { pose: 'down' };
  // Starting and stopping, a hauler keeps its paws in front, in case it carries something.
  const moving = kind === 'hauler' ? { pose: 'carry' } : holding;
  switch (anim) {
    case 'walk': o = { ...o, ...walking, ...holding }; phase = 'hold'; break;
    case 'idle': o = { ...o, ...holding, blink: f === 1 }; phase = 'hold'; break;
    case 'work':
      if (k.drill) {
        // Pulled back, then pushed in and shaking, sparks flying.
        o = { ...o, pose: 'tool', pull: [-3, 2, 1, 0][f], reach: [0, 0, -1, 0][f], shout: f === 1 || f === 2 };
        phase = 'hold';
        if (f === 1 || f === 2) spark = f - 1;
      } else if (k.hold) {
        if (f === 0) { o = { ...o, pose: 'raise', sx: 1.05, sy: 0.95 }; phase = 'up'; }
        else if (f < 3) { o = { ...o, pose: 'tool', reach: 2, pull: 2, sy: 0.94, sx: 1.06, shout: true }; phase = 'hit'; spark = f - 1; }
        else { o = { ...o, pose: 'tool', reach: 1 }; phase = 'rest'; }
      } else o = { ...o, pose: f % 2 ? 'up' : 'raise' };
      break;
    case 'carry': o = { ...o, ...walking, pose: 'carry' }; plank = !!k.plank; break;
    case 'push': o = { ...o, ...walking, pose: 'push', lean: 1, reach: 1 }; break;
    case 'drop': o = f === 0 ? { ...o, pose: 'up', bob: -1, shout: true } : { ...o, pose: 'push', reach: 3, lean: 1, bob: 1 }; break;
    case 'bonk':
      if (f === 0) o = { ...o, pose: 'spread', high: 2, dizzy: true, shout: true, step: 1 };
      else if (f === 1) o = { ...o, pose: 'down', sx: 1.3, sy: 0.72, drop: 2, blink: true };
      else if (f < 4) o = { ...o, pose: 'down', sit: true, dizzy: true };
      else o = { ...o, pose: 'spread', drop: 2, sy: 0.85, sx: 1.1 };
      break;
    case 'cheer': o = { ...o, pose: 'up', high: f, shout: true, bob: -f }; break;
    case 'sit': o = { ...o, pose: 'down', sit: true, blink: f === 1 }; break;
    case 'wave': o = { ...o, pose: 'wave', hand: f ? [6, -5.5] : [7, -2], shout: f === 1 }; break;
    case 'bow': o = { ...o, pose: 'down', drop: 3 + 3 * f, lean: 2 + 2 * f, sy: 0.95 - 0.05 * f, blink: true }; break;
    case 'dance': o = { ...o, pose: 'dance', side: f ? 1 : -1, step: f ? -1 : 1, shout: true }; break;
    case 'fly': o = { ...o, pose: 'spread', high: f ? 2 : 0, shout: true }; break;
    case 'turn': o = { ...o, pose: 'front', face: 0, step: 0.2 }; phase = 'rest'; break;
    case 'start': phase = 'hold'; o = { ...o, ...moving, feet: [[-4, 0], [3, 1]], lean: 1, tail: -2, swing: 1 }; break;
    case 'stop': phase = 'hold'; o = { ...o, ...moving, feet: [[1, 1], [4, 0]], lean: -1, sy: 0.94, sx: 1.05, tail: 2, swing: -1 }; break;
    case 'climb': {
      const r = climber(cv, cx, bottom, { gear: k.gear, dress: k.dress, side: [-1, 0, 1, 0][f], bob: [0, -1, 0, -1][f] });
      return r;
    }
    case 'set':
      o = f === 0 ? { ...o, pose: 'carry', low: 4, drop: 3, lean: 2, sy: 0.92, sx: 1.05 } : { ...o, pose: 'carry', low: 1, drop: 1, lean: 1 };
      break;
    case 'ride': o = { ...o, pose: 'push', reach: f ? -2 : -3, bob: f, tail: f }; break;
    default: throw new Error('no animation ' + anim);
  }
  // The drill only points forwards: turning, it is not shown.
  if (anim === 'turn' && k.drill) phase = null;
  const r = raccoon(cv, cx, bottom, { ...o, dress: k.dress });
  // Turning, a tool stands beside it on the ground.
  if (anim === 'turn' && r.hand) r.hand = [r.hand[0] + 6, r.hand[1]];
  if (plank) sprite(cv, PLANK, r.hand[0] - 8, r.hand[1] - 3);
  if (phase && k.hold) k.hold(cv, r, phase);
  if (spark >= 0) {
    const [x, y] = k.tip(r);
    sprite(cv, SPARK[spark], x - 3, y - 3 - (k.drill ? 0 : 2));
  }
  if (anim === 'bonk' && (f === 2 || f === 3)) {
    // Stars circling over the head.
    const around = f === 2 ? [[-6, -1], [2, -4], [7, 0]] : [[-4, -4], [5, -3], [-1, 0]];
    for (const [x, y] of around) sprite(cv, STAR, r.hx + x - 1, Math.round(r.top) + y - 3);
  }
}

// Raccoon sheet: a cell per frame; for each kind a row per animation (frames from the left). The feet
// stand at RACCOON_FOOT in every cell. Nothing may stick out of its cell.
const RACCOON_CELL = [56, 32];
const RACCOON_FOOT = [16, 29];
const COLUMNS = Math.max(...Object.values(ANIMS));
const MARGIN = 16;

function raccoonCell(kind, anim, f) {
  const [w, h] = RACCOON_CELL;
  const big = new Canvas(w + 2 * MARGIN, h + 2 * MARGIN);
  raccoonFrame(big, kind, anim, f, RACCOON_FOOT[0] + MARGIN, RACCOON_FOOT[1] + MARGIN);
  for (let y = 0; y < big.h; y++) for (let x = 0; x < big.w; x++) {
    const inside = x >= MARGIN && y >= MARGIN && x < MARGIN + w && y < MARGIN + h;
    if (!inside && big.get(x, y)) throw new Error(`raccoons: ${kind} ${anim} ${f} sticks out of its cell at ${x - MARGIN}, ${y - MARGIN}`);
  }
  const cv = new Canvas(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) cv.set(x, y, big.get(x + MARGIN, y + MARGIN));
  return cv;
}

function raccoonSheet() {
  const kinds = Object.keys(KINDS), anims = Object.keys(ANIMS), [w, h] = RACCOON_CELL;
  const cv = new Canvas(w * COLUMNS, h * kinds.length * anims.length);
  kinds.forEach((kind, ki) => anims.forEach((anim, ai) => {
    for (let f = 0; f < ANIMS[anim]; f++) cv.paste(raccoonCell(kind, anim, f), f * w, (ki * anims.length + ai) * h);
  }));
  return cv;
}

module.exports = { sheets: { raccoons: raccoonSheet }, reach, KINDS, ANIMS, SPARK, STAR, head, raccoonCell, raccoon, helmet, foot, BOB, TAIL };
