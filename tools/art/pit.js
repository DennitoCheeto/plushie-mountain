// The quarry in the pit (spec 06 §4, §5): the ladder, the plank walkways of the levels, the posts
// under them and the headframe over the shaft. Ladder, planks and post are tiles that repeat
// (`Shaft` draws them as long as they need to be); the headframe stands on the middle of its
// bottom row. Layouts are mirrored in src/art/pixel_art.gd.
'use strict';
const { P, Canvas, sprite, disc, beam } = require('./pixels');

// One rung of a ladder made of two old broom handles and a slat: repeats downwards.
function ladder() {
  const cv = new Canvas(8, 10);
  for (let y = 0; y < 10; y++) sprite(cv, ['ksk..ksk'], 0, y);
  // The rung, nailed on, a little lighter at the top.
  sprite(cv, ['kttttttk', 'ksssssrk', 'kkkkkkkk'], 0, 4);
  cv.set(1, 5, P.metal[3]);
  cv.set(6, 5, P.metal[3]);
  return cv;
}

// A plank of the walkway: boards on a beam, a nail, and a crack now and then. Repeats sideways.
function planks() {
  const cv = new Canvas(10, 4);
  sprite(cv, [
    'tttttsttts',
    'ssrssssrss',
    'rrqrrrrqrr',
    'kkkkkkkkkk',
  ], 0, 0);
  cv.set(2, 1, P.metal[3]);
  cv.set(7, 1, P.metal[2]);
  return cv;
}

// A post under the walkway, down to the junk: a beam with a band of metal. Repeats downwards.
function post() {
  const cv = new Canvas(4, 10);
  for (let y = 0; y < 10; y++) sprite(cv, ['ksrk'], 0, y);
  sprite(cv, ['kBBk'], 0, 6);
  return cv;
}

// The headframe over the shaft: two crooked beams leaning together, a cross beam, a cart wheel on
// top as a pulley and a hanging lamp. 36 wide, 40 tall, standing on its bottom middle.
function headframe() {
  const cv = new Canvas(36, 40);
  const wood = [P.wood[2], P.wood[3]];
  beam(cv, 4, 39, 15, 7, 2, wood);
  beam(cv, 31, 39, 20, 7, 2, wood);
  beam(cv, 7, 27, 28, 27, 1, [P.wood[1], P.wood[2]]);
  beam(cv, 10, 17, 25, 17, 1, [P.wood[1], P.wood[2]]);
  // The cart wheel: a rim, spokes and a hub.
  for (let y = -7; y <= 7; y++) for (let x = -7; x <= 7; x++) {
    const r = Math.hypot(x, y);
    if (r > 6.4) continue;
    if (r > 5.4) cv.set(18 + x, 7 + y, P.k);
    else if (r > 4.2) cv.set(18 + x, 7 + y, y < 0 ? P.metal[2] : P.metal[1]);
    else if (r > 3.4) cv.set(18 + x, 7 + y, P.k);
    // Spokes across the hole, the sky shows between them.
    else if (x === 0 || y === 0 || Math.abs(x) === Math.abs(y)) cv.set(18 + x, 7 + y, P.metal[2]);
  }
  disc(cv, 18, 7, 1, P.metal[3]);
  cv.set(18, 7, P.k);
  // A lamp on a wire from the cross beam.
  for (let y = 28; y <= 30; y++) cv.set(12, y, P.k);
  sprite(cv, ['kkk', 'kHk', 'kGk', '.k.'], 11, 31);
  return cv;
}

module.exports = { sheets: { ladder, planks, post, headframe } };
