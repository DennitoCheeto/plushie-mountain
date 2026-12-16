// The big workers (spec 05 §4 and §7): the bear in purple overalls (heavy walk, two-handed overhead
// smash, bonk, cheer) and the junk golem (heavy walk, stomp with a dust ring, cheer). Both face the
// player. The golem's chimney smoke and its blinking eyelids are extra pictures the game lays over
// every frame, so they move on whatever the golem does.
'use strict';
const { P, Canvas, bay, sprite, disc, beam, ell, recolour } = require('./pixels');
const { SPARK, STAR, reach } = require('./crew');

// The big workers' animations and their frames (`PixelArt.BIG_FRAMES`): a heavy walk of four steps.
const ANIMS = { walk: 4, work: 4, idle: 2, bonk: 5, cheer: 2, ride: 2 };
const COLUMNS = Math.max(...Object.values(ANIMS));

// ---------------------------------------------------------------- shared bits
function box(cv, x, y, w, h, ramp) {
  for (let yy = 0; yy < h; yy++) for (let xx = 0; xx < w; xx++) {
    const edge = xx === 0 || yy === 0 || xx === w - 1 || yy === h - 1;
    let c = ramp[1];
    if (edge) c = P.k;
    else if (yy === 1 || xx === 1) c = ramp[2];
    else if (yy === h - 2 || xx === w - 2) c = ramp[0];
    if (!edge && yy === 1 && xx <= 2 && ramp[3]) c = ramp[3];
    cv.set(x + xx, y + yy, c);
  }
}
// A puff of dust kicked up from the ground, dithered at its rim.
function dust(cv, cx, cy, r) {
  for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) {
    const d = Math.hypot(x, y * 1.4);
    if (d > r || (d > r - 1 && bay(cx + x, cy + y) < 0.5)) continue;
    cv.set(cx + x, cy + y, x + y > r * 0.3 ? P.wood[2] : P.wood[3]);
  }
}
// A flat ring of dust around the feet: rx wide, broken up so it reads as puffs.
function dustRing(cv, cx, bottom, rx, r) {
  for (let i = 0; i < 12; i++) {
    const t = (i / 12) * Math.PI * 2, x = cx + Math.cos(t) * rx, y = bottom - 2 - r + Math.sin(t) * 2;
    if (Math.sin(t) < -0.2) continue; // the back of the ring is hidden behind the feet
    dust(cv, Math.round(x), Math.round(y), r);
  }
}
// A puff of grey smoke.
function smoke(cv, cx, cy, r) {
  for (let y = -r; y <= r; y++) for (let x = -r; x <= r; x++) {
    const d = Math.hypot(x, y);
    if (d > r || (d > r - 1 && bay(cx + x, cy + y) < 0.5)) continue;
    cv.set(cx + x, cy + y, x + y > r * 0.3 ? P.metal[1] : P.metal[2]);
  }
}

// ---------------------------------------------------------------- the bear
// A brown bear in purple overalls standing on `bottom`, facing the player, turned a little to the
// right (the side it smashes on). o:
//   pose: 'down' (arms hanging, `swing` moves them), 'up' (paws clasped over the head: the wind-up),
//         'slam' (clasped paws slammed down to the right), 'rest' (paws low after the smash),
//         'spread' (arms out: flying), 'cheer' (paws up and apart, `high` higher), 'grip' (paws
//         low at the sides, holding a lift's rail)
//   lift: [left, right] how far each foot is off the ground; bob: body lower (> 0); sit
//   blink, dizzy, shout
function bear(cv, cx, bottom, o = {}) {
  const fur = P.wood, light = [P.wood[2], P.wood[3], P.wood[3], P.wood[3]], g = P.purple;
  const pawR = [P.k, fur[0], fur[1], fur[1]];
  const sit = !!o.sit, lift = o.lift || [0, 0], swing = o.swing || 0;
  const by = bottom + (o.bob || 0) + (sit ? 4 : 0);
  const sh = [[cx - 12, by - 29], [cx + 12, by - 29]];
  const paw = (x, y) => {
    ell(cv, fur, x, y, 4.5, 4);
    for (const c of [-2, 0, 2]) cv.set(x + c, y - 4, P.wood[3]);
  };
  // Every arm has a normal length (spec 08 §7, D5): a paw is never more than BEAR_ARM pixels from
  // its shoulder. Hanging, the paws reach the hips; up, they go out beside the ears.
  const arm = (s, x, y, from = sh[s < 0 ? 0 : 1]) => {
    reach('bear', ...from, x, y, BEAR_ARM);
    beam(cv, ...from, x, y, 7, [fur[1], fur[2]]);
  };
  // Arms that go up or out are behind the body and the head.
  if (o.pose === 'up') {
    // Wound up: both fists raised beside the ears.
    for (const s of [-1, 1]) { arm(s, cx + s * 19, by - 41); paw(cx + s * 19, by - 43); }
  } else if (o.pose === 'cheer') {
    const h = o.high || 0;
    for (const s of [-1, 1]) { arm(s, cx + s * 19, by - 40 - h); paw(cx + s * 19, by - 42 - h); }
  } else if (o.pose === 'spread') {
    for (const s of [-1, 1]) { arm(s, cx + s * 23, by - 38); paw(cx + s * 24, by - 39); }
  }
  // Legs and feet; sitting, the feet stick out to the sides.
  for (const [i, s] of [[0, -1], [1, 1]]) {
    if (sit) {
      ell(cv, fur, cx + s * 12, bottom - 4, 6, 4.5);
      ell(cv, pawR, cx + s * 16, bottom - 1.6, 5, 1.6);
      continue;
    }
    const up = lift[i];
    ell(cv, fur, cx + s * 8, bottom - 5 - up, 6, 5.5);
    ell(cv, pawR, cx + s * 9, bottom - 1.6 - up, 5, 1.6);
  }
  // Body: broad and round-shouldered, a light belly.
  const sy = o.sy || 1;
  const bcy = by - 18 * sy, inB = ell(cv, fur, cx, bcy, 16 * (o.sx || 1), 13 * sy);
  recolour(cv, cx - 9, bcy - 9, cx + 9, bcy + 10, (x, y) => inB(x, y) && ((x - cx) / 9) ** 2 + ((y - bcy - 1) / 9) ** 2 <= 1, fur, light);
  // Overalls: the legs part, the bib with its pocket, straps and two gold buttons.
  recolour(cv, cx - 18, by - 13, cx + 18, by, (x, y) => inB(x, y) && y >= by - 12, [...fur, ...light], [g[0], g[1], g[2], g[2], g[1], g[2], g[2], g[2]]);
  for (let y = by - 21; y < by - 12; y++) for (let x = cx - 6; x <= cx + 6; x++) {
    const edge = x === cx - 6 || x === cx + 6 || y === by - 21;
    cv.set(x, y, edge ? P.k : x < cx - 3 ? g[2] : g[1]);
  }
  for (let x = cx - 3; x <= cx + 3; x++) cv.set(x, by - 17, g[0]);
  for (const s of [-1, 1]) {
    for (let i = 0; i < 8; i++) { const x = cx + s * (5 + Math.round(i * 0.8)), y = by - 21 - i; cv.set(x, y, P.k); cv.set(x + s, y, g[1]); cv.set(x + 2 * s, y, P.k); }
    disc(cv, cx + s * 4, by - 19, 1, P.yellow[2]); cv.set(cx + s * 4, by - 19, P.yellow[3]);
  }
  // Head: round ears, light muzzle, big black nose, small friendly eyes.
  const hx = cx + 1, hy = by - 37 + (o.drop || 0);
  for (const s of [-1, 1]) { ell(cv, fur, hx + s * 9, hy - 8, 4, 4); ell(cv, [P.wood[1], P.wood[2], P.wood[2], P.wood[2]], hx + s * 9, hy - 7.5, 2, 2, { noOutline: true }); }
  ell(cv, fur, hx, hy, 12, 10);
  ell(cv, light, hx, hy + 4, 6, 4.2);
  ell(cv, [P.k, P.k, fur[0], P.metal[2]], hx, hy + 1.5, 2.6, 1.7);
  cv.set(hx - 1, hy + 1, P.metal[3]);
  if (o.shout) {
    for (const [x, y] of [[0, 3], [-2, 4], [-1, 4], [0, 4], [1, 4], [2, 4], [-2, 5], [2, 5], [-1, 6], [0, 6], [1, 6]]) cv.set(hx + x, hy + y, P.k);
    for (const [x, y] of [[-1, 5], [0, 5], [1, 5]]) cv.set(hx + x, hy + y, P.red[1]);
  } else {
    for (const [x, y] of [[0, 3], [0, 4], [-1, 5], [-2, 5], [1, 5], [2, 5]]) cv.set(hx + x, hy + y, P.k);
  }
  for (const s of [-1, 1]) {
    const ex = hx + s * 5 - (s < 0 ? 1 : 0), ey = hy - 3;
    if (o.dizzy) {
      for (const d of [-1, 0, 1]) { cv.set(ex + d, ey + d, P.k); cv.set(ex - d, ey + d, P.k); }
    } else if (o.blink) {
      for (const x of [-1, 0, 1, 2]) cv.set(ex + x, ey + 1, P.k);
    } else {
      for (const [x, y] of [[0, 0], [1, 0], [0, 1], [1, 1]]) cv.set(ex + x, ey + y, P.k);
      cv.set(ex, ey, P.eyeW);
    }
    for (let i = -1; i <= 2; i++) cv.set(ex + i, ey - 3 + (s * (i - 0.5) > 0 ? 0 : 1), fur[0]);
    cv.set(hx + s * 7, hy + 2, P.blush); cv.set(hx + s * 8, hy + 2, P.blush);
  }
  // Arms in front of the body.
  if (o.pose === 'slam') {
    // The shoulders hunch forwards and both arms come down in a V, the clasped paws hammering
    // down in front of the belly, just right of the middle.
    arm(-1, cx + 1, by - 16, [cx - 9, by - 27]); arm(1, cx + 6, by - 16, [cx + 9, by - 27]);
    ell(cv, fur, cx + 4, by - 14, 7, 4.5);
    for (const c of [-3, 0, 3, 6]) cv.set(cx + 2 + c, by - 18, P.wood[3]);
    cv.set(cx + 4, by - 15, P.k); cv.set(cx + 4, by - 14, P.k);
  } else if (o.pose === 'grip') {
    // The paws close over the rail, knuckles up.
    for (const s of [-1, 1]) {
      arm(s, cx + s * 15, by - 16);
      paw(cx + s * 15, by - 15);
      for (const c of [-2, 0, 2]) cv.set(cx + s * 15 + c, by - 13, P.k);
    }
  } else if (o.pose === 'rest') {
    arm(-1, cx - 15, by - 17); arm(1, cx + 18, by - 17);
    paw(cx - 15, by - 16); paw(cx + 18, by - 16);
  } else if (!['up', 'cheer', 'spread'].includes(o.pose)) {
    arm(-1, cx - 17 + swing, by - 17); arm(1, cx + 17 + swing, by - 17);
    paw(cx - 17 + swing, by - 16); paw(cx + 17 + swing, by - 16);
  }
  return { hx, hy, top: hy - 12 };
}

const BEAR_ARM = 15;
const BEAR_ANIMS = ['walk', 'work', 'idle', 'bonk', 'cheer', 'ride'];
const BEAR_CELL = [72, 80];
const BEAR_FOOT = [34, 77];

function bearFrame(cv, anim, f, cx, bottom) {
  switch (anim) {
    case 'walk': {
      // Heavy steps: a foot lands with a puff of dust (0, 2), then the other one lifts (1, 3).
      const lands = f % 2 === 0, side = f < 2 ? 0 : 1;
      const lift = [0, 0];
      if (!lands) lift[1 - side] = 3;
      bear(cv, cx, bottom, { pose: 'down', lift, bob: lands ? 1 : 0, swing: [1, 0, -1, 0][f] });
      if (lands) { const x = cx + (side ? 9 : -9); dust(cv, x - 6, bottom - 2, 2); dust(cv, x + 6, bottom - 2, 2); }
      break;
    }
    case 'work':
      if (f === 0) bear(cv, cx, bottom, { pose: 'up', sy: 1.04 });
      else if (f < 3) {
        bear(cv, cx, bottom, { pose: 'slam', bob: 2, sy: 0.92, sx: 1.04, shout: true });
        sprite(cv, SPARK[f - 1], cx + 10, bottom - 20);
        dust(cv, cx - 9 - f, bottom - 2, 1 + f); dust(cv, cx + 16 + f, bottom - 2, 1 + f);
      } else bear(cv, cx, bottom, { pose: 'rest', bob: 1 });
      break;
    case 'idle': bear(cv, cx, bottom, { pose: 'down', blink: f === 1 }); break;
    case 'bonk':
      if (f === 0) bear(cv, cx, bottom, { pose: 'spread', dizzy: true, shout: true, lift: [2, 0] });
      else if (f === 1) bear(cv, cx, bottom, { pose: 'down', sy: 0.85, sx: 1.1, bob: 3, blink: true });
      else if (f < 4) {
        const r = bear(cv, cx, bottom, { pose: 'down', sit: true, dizzy: true });
        const around = f === 2 ? [[-12, -1], [3, -5], [12, 0]] : [[-8, -5], [9, -3], [-1, 0]];
        for (const [x, y] of around) sprite(cv, STAR, r.hx + x - 1, r.top + y - 3);
      } else bear(cv, cx, bottom, { pose: 'spread', bob: 3, sy: 0.9 });
      break;
    case 'cheer': bear(cv, cx, bottom, { pose: 'cheer', high: f * 2, shout: true, bob: f ? -1 : 0 }); break;
    // Riding a lift, holding the rail; the platform bumps.
    case 'ride': bear(cv, cx, bottom, { pose: 'grip', bob: f, blink: f === 1 }); break;
    default: throw new Error('no bear animation ' + anim);
  }
}

// ---------------------------------------------------------------- the golem
// A junk golem standing on `bottom`, facing the player: barrel legs, a boiler belly with a fire
// door, tyre shoulders, pipe arms with junk-block fists and a bucket head with a chimney. Its head
// and chimney never move inside the picture (the eyelids and smoke are laid over them). o:
//   lift: [left, right] how far each leg is up; fists: [left, right] how far each fist is raised;
//   glow: the fire door flares up; dust: 0 none, 1 a small ring, 2 a wide ring.
const GOLEM_HEAD = 53; // the bucket's rim, above the feet
const GOLEM_CHIMNEY = [7, 58]; // the chimney's left edge and top, from the feet
function golem(cv, cx, bottom, o = {}) {
  const g = P.green, lift = o.lift || [0, 0], fists = o.fists || [0, 0];
  const hy = bottom - GOLEM_HEAD;
  // The chimney behind the head.
  const px = cx + GOLEM_CHIMNEY[0], py = bottom - GOLEM_CHIMNEY[1];
  for (let y = py; y < bottom - 40; y++) { cv.set(px, y, P.k); cv.set(px + 1, y, P.metal[2]); cv.set(px + 2, y, P.metal[0]); cv.set(px + 3, y, P.k); }
  for (let x = px - 1; x <= px + 4; x++) { cv.set(x, py, P.k); cv.set(x, py + 1, x < px + 2 ? P.metal[3] : P.metal[1]); cv.set(x, py + 2, P.k); }
  // Barrel legs on flat feet.
  for (const [i, s] of [[0, -1], [1, 1]]) {
    const up = lift[i];
    ell(cv, [P.k, P.ui[1], P.metal[0], P.metal[0]], cx + s * 8, bottom - 1.5 - up, 7, 2);
    box(cv, cx + s * 8 - 5, bottom - 15 - up, 11, 13, g);
    for (const yy of [3, 8]) for (let xx = 1; xx < 10; xx++) cv.set(cx + s * 8 - 5 + xx, bottom - 15 - up + yy, P.k);
  }
  // The boiler belly with chipped paint and rivets.
  const inT = ell(cv, g, cx, bottom - 29, 15, 13);
  const chips = [[-9, -6], [7, -8], [-11, 3], [10, 2], [-4, 8], [5, 9], [-7, -9], [11, -3], [-12, -2], [3, -10]];
  for (const [x, y] of chips) if (inT(cx + x, bottom - 29 + y) && inT(cx + x + 1, bottom - 29 + y)) { cv.set(cx + x, bottom - 29 + y, P.metal[1]); cv.set(cx + x + 1, bottom - 29 + y, P.metal[2]); }
  for (let a = 0; a < 16; a++) { const t = a * Math.PI / 8; cv.set(Math.round(cx + Math.cos(t) * 12.5), Math.round(bottom - 29 + Math.sin(t) * 10.5), P.metal[3]); }
  // The fire door, glowing from inside (brighter when it flares).
  box(cv, cx - 6, bottom - 32, 12, 10, P.metal);
  const fire = o.glow ? [P.yellow[3], P.yellow[3], P.yellow[2]] : [P.yellow[3], P.yellow[2], P.yellow[1]];
  for (let y = bottom - 30; y < bottom - 23; y++) for (let x = cx - 4; x < cx + 4; x++) cv.set(x, y, x % 2 === 0 ? P.k : y < bottom - 27 ? fire[0] : y < bottom - 25 ? fire[1] : fire[2]);
  if (o.glow) for (const [x, y] of [[-7, -33], [6, -33], [-7, -21], [6, -21]]) cv.set(cx + x, bottom + y, P.yellow[2]);
  // Tyre shoulders, pipe arms, junk-block fists.
  for (const [i, s] of [[0, -1], [1, 1]]) {
    const up = -fists[i];
    beam(cv, cx + s * 15, bottom - 37, cx + s * 20, bottom - 22 + up, 4, [P.metal[1], P.metal[2]]);
    disc(cv, cx + s * 15, bottom - 37, 6, P.k); disc(cv, cx + s * 15, bottom - 37, 5, P.ui[1]); disc(cv, cx + s * 15, bottom - 37, 2, P.k); cv.set(cx + s * 15, bottom - 37, P.metal[2]);
    cv.set(cx + s * 15 - 2, bottom - 41, P.metal[0]); cv.set(cx + s * 15 - 3, bottom - 40, P.metal[0]);
    box(cv, cx + s * 20 - 7, bottom - 24 + up, 14, 11, g);
    for (let xx = -4; xx <= 4; xx += 4) for (let y = 0; y < 3; y++) cv.set(cx + s * 20 + xx, bottom - 16 + up + y, P.k);
    for (let xx = -6; xx <= 6; xx++) cv.set(cx + s * 20 + xx, bottom - 23 + up, P.metal[2]);
  }
  // Moss on the left shoulder.
  for (const [x, y] of [[-17, -43], [-16, -44], [-14, -43], [-13, -45], [-12, -43], [-18, -42]]) cv.set(cx + x, bottom + y, y < -43 ? g[3] : g[2]);
  // The bucket head: glowing eyes, a grille mouth and a spring antenna with a red light.
  for (let yy = 0; yy <= 11; yy++) {
    const half = 6 + yy * 0.25;
    for (let x = Math.round(-half); x <= Math.round(half); x++) {
      const edge = yy === 0 || yy === 11 || Math.abs(x) >= Math.round(half);
      cv.set(cx + x, hy + yy, edge ? P.k : yy === 1 ? g[3] : x < -2 ? g[2] : x > 3 ? g[0] : g[1]);
    }
  }
  for (let x = -8; x <= 8; x++) { cv.set(cx + x, hy + 11, P.k); cv.set(cx + x, hy + 10, x < 0 ? P.metal[2] : P.metal[1]); }
  golemEyes(cv, cx, hy, false);
  for (let x = -3; x <= 3; x += 2) cv.set(cx + x, hy + 8, P.k);
  for (let i = 0; i < 6; i++) cv.set(cx + (i % 2 ? 1 : -1), hy - 1 - i, P.metal[2]);
  disc(cv, cx, hy - 8, 1, P.k); cv.set(cx, hy - 8, P.red[2]);
  if (o.dust) dustRing(cv, cx, bottom, o.dust === 1 ? 17 : 27, o.dust === 1 ? 2 : 3);
}
// The eyes: two glowing crosses, or shut (a dark slit with the bucket's paint around it).
function golemEyes(cv, cx, hy, shut) {
  const paint = (x) => (x < -2 ? P.green[2] : x > 3 ? P.green[0] : P.green[1]);
  for (const s of [-1, 1]) {
    if (shut) {
      for (const [a, b] of [[0, -1], [0, 1]]) cv.set(cx + s * 3 + a, hy + 5 + b, paint(s * 3 + a));
      for (let i = 1; i <= 4; i++) cv.set(cx + s * i, hy + 5, i === 1 ? paint(s) : P.k);
      continue;
    }
    for (let i = 0; i < 3; i++) cv.set(cx + s * (2 + i), hy + 5, i === 0 ? P.yellow[3] : P.yellow[2]);
    for (const [a, b] of [[0, -1], [0, 1]]) cv.set(cx + s * 3 + a, hy + 5 + b, P.yellow[1]);
  }
}

const GOLEM_ANIMS = ['walk', 'work', 'idle', 'cheer'];
const GOLEM_CELL = [80, 100];
const GOLEM_FOOT = [40, 97];
// The extra row: the chimney smoke (four frames, from the left), then the shut eyes.
const SMOKE_FRAMES = 4;

function golemFrame(cv, anim, f, cx, bottom) {
  switch (anim) {
    case 'walk': {
      // Heavy steps: a leg lifts (0, 2) and the other fist swings forwards, then it lands (1, 3).
      const up = f % 2 === 0, side = f < 2 ? 0 : 1;
      const lift = [0, 0], fists = [0, 0];
      if (up) { lift[side] = 4; fists[1 - side] = 3; }
      golem(cv, cx, bottom, { lift, fists, dust: 0 });
      if (!up) { const x = cx + (side ? 8 : -8); dust(cv, x - 8, bottom - 2, 2); dust(cv, x + 8, bottom - 2, 2); }
      break;
    }
    // One leg up, fists raised; slam, a small dust ring; the ring spreads; standing again.
    case 'work':
      if (f === 0) golem(cv, cx, bottom, { lift: [0, 9], fists: [6, 6], glow: true });
      else if (f === 1) golem(cv, cx, bottom, { fists: [-2, -2], glow: true, dust: 1 });
      else if (f === 2) golem(cv, cx, bottom, { fists: [-1, -1], dust: 2 });
      else golem(cv, cx, bottom, {});
      break;
    case 'idle': golem(cv, cx, bottom, { glow: f === 1 }); break;
    case 'cheer': golem(cv, cx, bottom, { fists: [14 + f * 3, 14 + f * 3], glow: true, lift: f ? [0, 1] : [1, 0] }); break;
    default: throw new Error('no golem animation ' + anim);
  }
}
// Smoke rising from the chimney: three puffs, a third of a loop apart, growing and drifting as they
// rise (thirds, so that no two frames look the same).
function golemSmoke(cv, f, cx, bottom) {
  const x0 = cx + GOLEM_CHIMNEY[0] + 1.5, y0 = bottom - GOLEM_CHIMNEY[1] - 3;
  for (const k of [0, 1, 2]) {
    const t = ((f + (k * SMOKE_FRAMES) / 3) % SMOKE_FRAMES) / SMOKE_FRAMES;
    smoke(cv, Math.round(x0 + t * 9), Math.round(y0 - 1 - t * 26), Math.round(2 + t * 4));
  }
}

// ---------------------------------------------------------------- the sheets
// One cell per frame, a row per animation (frames from the left); the feet at `foot` in every cell
// (the lowest drawn row: the outline under the feet, one below where they are drawn). Nothing may
// stick out of its cell.
const MARGIN = 24;
function cellOf(name, size, draw, feet = true) {
  const [w, h] = size;
  const big = new Canvas(w + 2 * MARGIN, h + 2 * MARGIN);
  draw(big, MARGIN);
  let lowest = -1;
  for (let y = 0; y < big.h; y++) for (let x = 0; x < big.w; x++) {
    if (!big.get(x, y)) continue;
    lowest = Math.max(lowest, y - MARGIN);
    const inside = x >= MARGIN && y >= MARGIN && x < MARGIN + w && y < MARGIN + h;
    if (!inside) throw new Error(`${name} sticks out of its cell at ${x - MARGIN}, ${y - MARGIN}`);
  }
  const cv = new Canvas(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) cv.set(x, y, big.get(x + MARGIN, y + MARGIN));
  return { cv, lowest };
}

function animSheet(name, anims, cell, foot, frame, extra) {
  const [w, h] = cell;
  const cv = new Canvas(w * COLUMNS, h * (anims.length + (extra ? 1 : 0)));
  anims.forEach((anim, row) => {
    for (let f = 0; f < ANIMS[anim]; f++) {
      const one = cellOf(`${name} ${anim} ${f}`, cell, (big, m) => frame(big, anim, f, foot[0] + m, foot[1] - 1 + m));
      if (one.lowest !== foot[1]) throw new Error(`${name} ${anim} ${f}: feet at ${one.lowest}, not ${foot[1]}`);
      cv.paste(one.cv, f * w, row * h);
    }
  });
  if (extra) extra.forEach((draw, i) => cv.paste(cellOf(`${name} extra ${i}`, cell, (big, m) => draw(big, foot[0] + m, foot[1] - 1 + m)).cv, i * w, anims.length * h));
  return cv;
}

const bearSheet = () => animSheet('bear', BEAR_ANIMS, BEAR_CELL, BEAR_FOOT, bearFrame);
const golemSheet = () => animSheet('golem', GOLEM_ANIMS, GOLEM_CELL, GOLEM_FOOT, golemFrame, [
  ...[...Array(SMOKE_FRAMES).keys()].map((f) => (cv, cx, bottom) => golemSmoke(cv, f, cx, bottom)),
  (cv, cx, bottom) => golemEyes(cv, cx, bottom - GOLEM_HEAD, true),
]);

module.exports = { sheets: { bear: bearSheet, golem: golemSheet } };
