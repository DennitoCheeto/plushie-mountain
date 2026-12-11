// The quarry in the pit (spec 06 §4, §5): the ladder, the plank walkways of the levels, the posts
// under them, the headframe over the shaft, and the lift: its platform and the frame over its well. Ladder, planks and post are tiles that repeat
// (`Shaft` draws them as long as they need to be); the headframe stands on the middle of its
// bottom row. Layouts are mirrored in src/art/pixel_art.gd.
'use strict';
const { P, Canvas, sprite, disc, beam, rot } = require('./pixels');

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

// The floor under a level (spec 07 §8): junk packed hard under the planks, lumps of wood, tin and
// cloth in dark colours with black seams, a ragged edge at the bottom. Repeats sideways.
function floor() {
  const cv = new Canvas(16, 7);
  // Each lump: x, y, width, height, colour. Dark ends of the ramps, so that it reads as packed ground.
  const lumps = [
    [0, 0, 4, 2, P.wood[1]], [4, 0, 3, 3, P.metal[0]], [7, 0, 5, 2, P.wood[0]], [12, 0, 4, 3, P.red[1]],
    [0, 2, 3, 3, P.metal[1]], [3, 3, 4, 2, P.green[1]], [7, 2, 3, 3, P.wood[1]], [10, 2, 2, 3, P.purple[1]],
    [12, 3, 4, 2, P.metal[0]], [0, 5, 5, 1, P.wood[0]], [5, 5, 4, 1, P.metal[0]], [9, 5, 4, 1, P.red[0]],
    [13, 5, 3, 1, P.wood[1]],
  ];
  for (const [x0, y0, w, h, c] of lumps) {
    for (let y = y0; y < y0 + h; y++) for (let x = x0; x < x0 + w; x++) cv.set(x, y, c);
    // A black seam on the right and the bottom of each lump, a lighter pixel at its top left.
    for (let y = y0; y < y0 + h; y++) cv.set(x0 + w - 1, y, P.k);
    if (h > 1) for (let x = x0; x < x0 + w; x++) cv.set(x, y0 + h - 1, P.k);
    if (w > 2 && h > 1) cv.set(x0, y0, P.up[c]);
  }
  // The ragged bottom edge: black where it hangs down, nothing between.
  sprite(cv, ['kk.kkk..kkkk.kk.'], 0, 6);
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

// The lift's platform: an old pallet with a metal edge, two pipe posts, a rail across, and a wooden
// bar on top with the hook for the rope in the middle. 40 wide (the well), 30 tall; the pallet's top
// is row 26.
function lift() {
  const cv = new Canvas(40, 30);
  // The hook and the bar.
  sprite(cv, ['.kk.', 'kBDk', '.kB.'], 18, 0);
  sprite(cv, ['k'.repeat(40)], 0, 3);
  sprite(cv, ['k' + 't'.repeat(38) + 'k'], 0, 4);
  sprite(cv, ['k' + 'srrsrsrrsrrsrsrrsrrsrsrrsrrsrsrrsrrsrsrr'.slice(0, 38) + 'k'], 0, 5);
  sprite(cv, ['k'.repeat(40)], 0, 6);
  // The pipe posts down to the pallet, with a rail across them.
  for (let y = 7; y < 26; y++) {
    sprite(cv, ['kCBk'], 0, y);
    sprite(cv, ['kCBk'], 36, y);
  }
  sprite(cv, ['k'.repeat(34)], 3, 15);
  sprite(cv, ['C'.repeat(32)], 4, 16);
  sprite(cv, ['k'.repeat(34)], 3, 17);
  // The pallet: boards, the gaps between them, and a metal edge under it.
  sprite(cv, ['k' + 'ttstttsttttsttstttsttttsttstttsttttsttt'.slice(0, 38) + 'k'], 0, 26);
  sprite(cv, ['k' + 'rqrrrqrrrrqrrqrrrqrrrrqrrqrrrqrrrrqrrrrr'.slice(0, 38) + 'k'], 0, 27);
  sprite(cv, ['kBCCBCCBCCBCCBCCBCCBCCBCCBCCBCCBCCBCCBCk'], 0, 28);
  sprite(cv, ['k'.repeat(40)], 0, 29);
  cv.set(4, 26, P.metal[3]);
  cv.set(35, 26, P.metal[3]);
  return cv;
}

// The frame over a lift well: two legs leaning in, a beam across, a pulley wheel on top and a crank
// drum with rope wound on it on the left leg. 48 wide, 44 tall, standing on its bottom middle.
function liftframe() {
  const cv = new Canvas(48, 44);
  const wood = [P.wood[2], P.wood[3]];
  beam(cv, 3, 43, 17, 9, 2, wood);
  beam(cv, 44, 43, 30, 9, 2, wood);
  beam(cv, 9, 29, 38, 29, 1, [P.wood[1], P.wood[2]]);
  beam(cv, 14, 10, 33, 10, 2, [P.metal[1], P.metal[2]]);
  // The pulley: a rim, spokes and a hub.
  for (let y = -6; y <= 6; y++) for (let x = -6; x <= 6; x++) {
    const r = Math.hypot(x, y);
    if (r > 5.4) continue;
    if (r > 4.4) cv.set(24 + x, 6 + y, P.k);
    else if (r > 3.2) cv.set(24 + x, 6 + y, y < 0 ? P.metal[3] : P.metal[2]);
    else if (r > 2.4) cv.set(24 + x, 6 + y, P.k);
    else if (x === 0 || y === 0) cv.set(24 + x, 6 + y, P.metal[2]);
  }
  cv.set(24, 6, P.k);
  // The crank drum: a barrel with rope wound on, and its handle.
  sprite(cv, [
    '.kkkkkk.',
    'kBsrsrBk',
    'kCrsrsCk',
    'kBsrsrBk',
    '.kkkkkk.',
  ], 2, 31);
  sprite(cv, ['kk', 'kG', 'kk'], 10, 31);
  return cv;
}

// The conveyor belt's band: dark rubber with a lit top and a ridge every 4 pixels, so that it can be
// seen moving. Repeats sideways (`Conveyors` slides it along as the belt runs). 8 wide, 4 tall.
function belt() {
  const cv = new Canvas(8, 4);
  sprite(cv, [
    'kkkkkkkk',
    'BBBDBBBD',
    'AAAkAAAk',
    'kkkkkkkk',
  ], 0, 0);
  return cv;
}

// The belt's frame under the band: a wooden rail with the hubs of the rollers in it. Repeats
// sideways, standing still. 8 wide, 4 tall.
function beltframe() {
  const cv = new Canvas(8, 4);
  sprite(cv, [
    'tttttttt',
    'rrCrrrrr',
    'qqqqqqqq',
    'kkkkkkkk',
  ], 0, 0);
  cv.set(2, 2, P.metal[1]);
  return cv;
}

// A drum at each end of a belt: a metal wheel with spokes and a hub, as tall as band and frame. Two
// pictures, turned by an eighth, so that it spins while the belt runs. 8 wide, 8 tall each.
function beltdrum() {
  const cv = new Canvas(16, 8);
  for (const [frame, cross] of [[0, true], [1, false]]) {
    const cx = frame * 8 + 3.5;
    for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) {
      const dx = x - 3.5, dy = y - 3.5, r = Math.hypot(dx, dy);
      if (r > 4.0) continue;
      let c = r > 3.0 ? P.k : r > 2.0 ? (dy < 0 ? P.metal[3] : P.metal[2]) : P.metal[1];
      const spoke = cross ? Math.abs(dx) < 0.6 || Math.abs(dy) < 0.6 : Math.abs(Math.abs(dx) - Math.abs(dy)) < 0.6;
      if (r <= 3.0 && r > 1.0 && spoke) c = P.k;
      if (r <= 1.0) c = P.k;
      cv.set(cx - 3.5 + x, y, c);
    }
  }
  return cv;
}

// The crank of the hand-cranked belt (spec 07 §6, era 1): an iron arm with a wooden handle on the hub
// of its start drum. Four pictures, a quarter turn each, so that it turns while the belt runs. 12 x 12
// each, the hub in the middle.
function beltcrank() {
  const cv = new Canvas(48, 12);
  for (let frame = 0; frame < 4; frame++) {
    const ang = frame * Math.PI / 2 - Math.PI / 4;
    const cx = frame * 12 + 5.5, cy = 5.5;
    const hx = cx + Math.cos(ang) * 4, hy = cy + Math.sin(ang) * 4;
    beam(cv, cx, cy, hx, hy, 1, [P.metal[1], P.metal[2]]);
    disc(cv, hx, hy, 1, P.k);
    cv.set(hx, hy, P.wood[2]);
    disc(cv, cx, cy, 1, P.k);
    cv.set(cx, cy, P.metal[3]);
  }
  return cv;
}

// The junk pipe (spec 07 §6, era 3): a glass tube with iron bands, so that the junk shooting up it
// can be seen. A piece of it standing (10 wide, repeats downwards) and lying (repeats sideways).
const PIPE = [
  'kMNMMMMMMk',
  'kMNMMMMMMk',
  'kMNMMMMMMk',
  'kMNMMMMMMk',
  'kMNMMMMMMk',
  'kMNMMMMMMk',
  'kBCCCCCCBk',
  'kABBBBBBAk',
];
function pipe() {
  const cv = new Canvas(10, 8);
  sprite(cv, PIPE, 0, 0);
  return cv;
}
function pipeside() {
  const cv = new Canvas(8, 10);
  sprite(cv, rot(PIPE, 1), 0, 0);
  return cv;
}

module.exports = { sheets: { ladder, planks, floor, post, headframe, lift, liftframe, belt, beltframe, beltdrum, beltcrank, pipe, pipeside } };
