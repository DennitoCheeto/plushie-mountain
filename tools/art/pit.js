// The quarry in the pit (spec 06 §4, §5): the ladder, the metal walkways of the levels, the struts
// under them, the headframe over the shaft, and the lift: its platform and the frame over its well. Ladder, grate, strut and post are tiles that repeat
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

// The walkway of a level (spec 08b §6): a thin metal grid, a bright rail to walk on and a zigzag of
// wire under it that the ground shows through. Nothing else in the pit looks like it. Repeats sideways.
function grate() {
  const cv = new Canvas(8, 5);
  sprite(cv, [
    'DCCCDCCC',
    'kkkkkkkk',
    'C..CC..C',
    '.BB..BB.',
    'AAAAAAAA',
  ], 0, 0);
  return cv;
}

// What holds a walkway up: a thin dark rod of steel with a clamp. Repeats downwards.
function strut() {
  const cv = new Canvas(2, 12);
  for (let y = 0; y < 12; y++) sprite(cv, ['Ak'], 0, y);
  sprite(cv, ['BA', 'kk'], 0, 5);
  return cv;
}

// A post of the shaft, the lift wells and the belts' legs: a beam with a band of metal. Repeats downwards.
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

// The conveyor belt's band: black rubber with a yellow cleat every 8 pixels, so that it can be told from
// the metal walkway and seen moving. Repeats sideways (`Conveyors` slides it along as the belt runs). 8
// wide, 4 tall.
function belt() {
  const cv = new Canvas(8, 4);
  sprite(cv, [
    'kkkkkkkk',
    'AAAAAAAG',
    '11111111',
    'kkkkkkkk',
  ], 0, 0);
  return cv;
}

// The belt's frame under the band: a wooden rail with the rollers the band runs on. Repeats sideways,
// standing still. 8 wide, 4 tall.
function beltframe() {
  const cv = new Canvas(8, 4);
  sprite(cv, [
    'kDCkssss',
    'kCBkrrrr',
    'qkkqqqqq',
    'kkkkkkkk',
  ], 0, 0);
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

const SHEETS = { ladder, grate, strut, post, headframe, lift, liftframe, belt, beltframe, beltdrum, beltcrank, pipe, pipeside };
module.exports = { sheets: SHEETS, ...SHEETS };
