// The Foreman (spec 07 §9): an old raccoon with a white hard hat, a brown vest, a bushy white
// moustache and eyebrows, and a clipboard. He is drawn with the crew's own raccoon (crew.js), so he
// looks like one of them. A row per animation (`PixelArt.FOREMAN_FRAMES`), the feet at FOREMAN_FOOT.
'use strict';
const { P, Canvas, sprite } = require('./pixels');
const { raccoon, helmet, foot, BOB, TAIL } = require('./crew');

const FOREMAN_CELL = [48, 40];
const FOREMAN_FOOT = [20, 36];
// walk: a stride; talk: mouth open, closed, blinking; point: up at the bubble, mouth open and shut;
// wave: paw out, paw up (waving goodbye).
const ANIMS = { walk: 8, talk: 3, point: 2, wave: 2 };
const COLUMNS = Math.max(...Object.values(ANIMS));
const MARGIN = 16;

// The clipboard: a wooden board, white paper with lines, a metal clip on top.
const CLIPBOARD = [
  '..kkk..',
  'kkkBkkk',
  'kswwwsk',
  'ksCCCsk',
  'kswwwsk',
  'ksCCCsk',
  'kswwwsk',
  'kkkkkkk',
];
// White hard hat: shaded from grey to white.
const HAT = [P.metal[1], P.metal[2], P.metal[3], P.eyeW];

// Old: white bushy eyebrows over the mask and a moustache drooping either side of the mouth, and
// his hard hat. `face` is where the head looks (1 to the right, 0 at the player).
function dress(face) {
  return (cv, r) => {
    const fcx = Math.round(r.hx + face * 1), ey = Math.round(r.hy - 1.9), ny = Math.round(r.hy + 1.44);
    for (const e of [-1, 1]) {
      const ex = fcx + e * 3;
      for (const dx of [-2, -1, 0, 1]) cv.set(ex + dx * e, ey - 2, P.eyeW);
      cv.set(ex + 2 * e, ey - 3, P.eyeW);
      // The moustache: from beside the nose out and down.
      cv.set(fcx + e * 2, ny + 1, P.eyeW);
      cv.set(fcx + e * 3, ny + 1, P.eyeW);
      cv.set(fcx + e * 3, ny + 2, P.metal[3]);
      cv.set(fcx + e * 4, ny + 2, P.eyeW);
      cv.set(fcx + e * 4, ny + 3, P.metal[3]);
    }
    helmet(cv, r.hx, Math.round(r.top - 2), 6, HAT);
  };
}

function frame(cv, anim, f, cx, bottom) {
  const gear = P.wood;
  let o, held = 'hand';
  switch (anim) {
    case 'walk':
      o = { feet: [foot(f), foot(f + 4)], bob: BOB[f % 8], tail: TAIL[f % 8], pose: 'tool', reach: 1 };
      break;
    case 'talk':
      o = { pose: 'front', face: 0, step: 0.2, shout: f === 0, blink: f === 2 };
      break;
    case 'point':
      // The front paw up and forwards, at his speech bubble; the clipboard under the other arm.
      o = { pose: 'wave', hand: [6.5, -5], shout: f === 0, tail: f };
      held = 'tucked';
      break;
    case 'wave':
      o = { pose: 'wave', hand: f ? [6, -5.5] : [7, -2.5], shout: f === 1 };
      held = 'tucked';
      break;
    default: throw new Error('no animation ' + anim);
  }
  const face = o.face ?? 1;
  const r = raccoon(cv, cx, bottom, { ...o, gear, dress: dress(face) });
  if (held === 'tucked') sprite(cv, CLIPBOARD, Math.round(cx - 6), Math.round(r.bcy - 3));
  else sprite(cv, CLIPBOARD, r.hand[0] - 3, r.hand[1] - 6);
  if (anim === 'point') {
    // A raised finger over the paw.
    const [x, y] = r.hand;
    cv.set(x + 1, y - 2, P.k); cv.set(x + 1, y - 3, P.k); cv.set(x + 2, y - 3, P.k); cv.set(x + 2, y - 2, P.metal[2]);
  }
}

function foremanCell(anim, f) {
  const [w, h] = FOREMAN_CELL;
  const big = new Canvas(w + 2 * MARGIN, h + 2 * MARGIN);
  frame(big, anim, f, FOREMAN_FOOT[0] + MARGIN, FOREMAN_FOOT[1] + MARGIN);
  for (let y = 0; y < big.h; y++) for (let x = 0; x < big.w; x++) {
    const inside = x >= MARGIN && y >= MARGIN && x < MARGIN + w && y < MARGIN + h;
    if (!inside && big.get(x, y)) throw new Error(`foreman: ${anim} ${f} sticks out of its cell at ${x - MARGIN}, ${y - MARGIN}`);
  }
  const cv = new Canvas(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) cv.set(x, y, big.get(x + MARGIN, y + MARGIN));
  return cv;
}

function foremanSheet() {
  const anims = Object.keys(ANIMS), [w, h] = FOREMAN_CELL;
  const cv = new Canvas(w * COLUMNS, h * anims.length);
  anims.forEach((anim, ai) => {
    for (let f = 0; f < ANIMS[anim]; f++) cv.paste(foremanCell(anim, f), f * w, ai * h);
  });
  return cv;
}

module.exports = { sheets: { foreman: foremanSheet } };
