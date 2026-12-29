// The screen and the menus (spec 05 §9): a pixel font, the frames of panels, cards and buttons, and the
// icons. Mirrored in src/art/pixel_art.gd (FONT_*, FRAME_*, ICON_*).
//
// - font.png: one row of FONT_CELL cells, one per character of FONT_CHARS, left aligned. A letter is
//   white with a dark outline all round (baked in, so the game can colour the white and keep the
//   outline). The game reads each letter's width from its pixels.
// - frames.png and icons.png are drawn at one art pixel per pixel and then blown up UI_SCALE times,
//   because a nine-patch frame and a button icon are drawn at the size of their picture.
'use strict';
const { P, Canvas, disc } = require('./pixels');
const { head } = require('./crew');

const UI_SCALE = 3;

// ---------------------------------------------------------------- the font
// Each letter: [first row, rows]. Row 0 is the top of a capital, row 6 the baseline, rows 7-8 hang
// below it. A letter is as wide as its rows.
const FONT_CHARS = ' !"#$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ[\\]^_`abcdefghijklmnopqrstuvwxyz{|}~·';
const FONT_INK = [5, 9]; // widest letter, rows from the top of a capital to the bottom of a "g"
const FONT_CELL = [FONT_INK[0] + 2, FONT_INK[1] + 2];
const FONT_ASCENT = 8; // the outline row and the seven rows of a capital
const SPACE_WIDTH = 2;
const G = {
  ' ': [0, ['..']],
  '!': [0, ['#', '#', '#', '#', '#', '.', '#']],
  '"': [0, ['#.#', '#.#']],
  '#': [0, ['.#.#.', '.#.#.', '#####', '.#.#.', '#####', '.#.#.', '.#.#.']],
  $: [0, ['..#..', '.####', '#.#..', '.###.', '..#.#', '####.', '..#..']],
  '%': [0, ['##..#', '##.#.', '...#.', '..#..', '.#...', '.#.##', '#..##']],
  '&': [0, ['.##..', '#..#.', '#.#..', '.#...', '#.#.#', '#..#.', '.##.#']],
  "'": [0, ['#', '#']],
  '(': [0, ['.#', '#.', '#.', '#.', '#.', '#.', '.#']],
  ')': [0, ['#.', '.#', '.#', '.#', '.#', '.#', '#.']],
  '*': [1, ['#.#', '.#.', '#.#']],
  '+': [2, ['.#.', '###', '.#.']],
  ',': [5, ['.#', '.#', '#.']],
  '-': [3, ['###']],
  '.': [6, ['#']],
  '/': [0, ['..#', '..#', '.#.', '.#.', '.#.', '#..', '#..']],
  0: [0, ['.##.', '#..#', '#.##', '##.#', '#..#', '#..#', '.##.']],
  1: [0, ['.#.', '##.', '.#.', '.#.', '.#.', '.#.', '###']],
  2: [0, ['.##.', '#..#', '...#', '..#.', '.#..', '#...', '####']],
  3: [0, ['###.', '...#', '...#', '.##.', '...#', '...#', '###.']],
  4: [0, ['#..#', '#..#', '#..#', '####', '...#', '...#', '...#']],
  5: [0, ['####', '#...', '#...', '###.', '...#', '...#', '###.']],
  6: [0, ['.##.', '#...', '#...', '###.', '#..#', '#..#', '.##.']],
  7: [0, ['####', '...#', '...#', '..#.', '.#..', '.#..', '.#..']],
  8: [0, ['.##.', '#..#', '#..#', '.##.', '#..#', '#..#', '.##.']],
  9: [0, ['.##.', '#..#', '#..#', '.###', '...#', '...#', '.##.']],
  ':': [2, ['#', '.', '.', '.', '#']],
  ';': [2, ['.#', '..', '..', '..', '.#', '#.']],
  '<': [1, ['..#', '.#.', '#..', '.#.', '..#']],
  '=': [2, ['###', '...', '###']],
  '>': [1, ['#..', '.#.', '..#', '.#.', '#..']],
  '?': [0, ['.##.', '#..#', '...#', '..#.', '.#..', '....', '.#..']],
  '@': [0, ['.###.', '#...#', '#.###', '#.#.#', '#.##.', '#....', '.###.']],
  A: [0, ['.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#']],
  B: [0, ['####.', '#...#', '#...#', '####.', '#...#', '#...#', '####.']],
  C: [0, ['.###.', '#...#', '#....', '#....', '#....', '#...#', '.###.']],
  D: [0, ['####.', '#...#', '#...#', '#...#', '#...#', '#...#', '####.']],
  E: [0, ['####', '#...', '#...', '###.', '#...', '#...', '####']],
  F: [0, ['####', '#...', '#...', '###.', '#...', '#...', '#...']],
  G: [0, ['.###.', '#...#', '#....', '#.###', '#...#', '#...#', '.###.']],
  H: [0, ['#...#', '#...#', '#...#', '#####', '#...#', '#...#', '#...#']],
  I: [0, ['###', '.#.', '.#.', '.#.', '.#.', '.#.', '###']],
  J: [0, ['...#', '...#', '...#', '...#', '...#', '#..#', '.##.']],
  K: [0, ['#...#', '#..#.', '#.#..', '##...', '#.#..', '#..#.', '#...#']],
  L: [0, ['#...', '#...', '#...', '#...', '#...', '#...', '####']],
  M: [0, ['#...#', '##.##', '#.#.#', '#.#.#', '#...#', '#...#', '#...#']],
  N: [0, ['#...#', '##..#', '#.#.#', '#..##', '#...#', '#...#', '#...#']],
  O: [0, ['.###.', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.']],
  P: [0, ['####.', '#...#', '#...#', '####.', '#....', '#....', '#....']],
  Q: [0, ['.###.', '#...#', '#...#', '#...#', '#.#.#', '#..#.', '.##.#']],
  R: [0, ['####.', '#...#', '#...#', '####.', '#.#..', '#..#.', '#...#']],
  S: [0, ['.####', '#....', '#....', '.###.', '....#', '....#', '####.']],
  T: [0, ['#####', '..#..', '..#..', '..#..', '..#..', '..#..', '..#..']],
  U: [0, ['#...#', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.']],
  V: [0, ['#...#', '#...#', '#...#', '#...#', '.#.#.', '.#.#.', '..#..']],
  W: [0, ['#...#', '#...#', '#...#', '#.#.#', '#.#.#', '##.##', '#...#']],
  X: [0, ['#...#', '#...#', '.#.#.', '..#..', '.#.#.', '#...#', '#...#']],
  Y: [0, ['#...#', '#...#', '.#.#.', '..#..', '..#..', '..#..', '..#..']],
  Z: [0, ['#####', '....#', '...#.', '..#..', '.#...', '#....', '#####']],
  '[': [0, ['##', '#.', '#.', '#.', '#.', '#.', '##']],
  '\\': [0, ['#..', '#..', '.#.', '.#.', '.#.', '..#', '..#']],
  ']': [0, ['##', '.#', '.#', '.#', '.#', '.#', '##']],
  '^': [0, ['.#.', '#.#']],
  _: [7, ['####']],
  '`': [0, ['#.', '.#']],
  a: [2, ['.##.', '...#', '.###', '#..#', '.###']],
  b: [0, ['#...', '#...', '###.', '#..#', '#..#', '#..#', '###.']],
  c: [2, ['.###', '#...', '#...', '#...', '.###']],
  d: [0, ['...#', '...#', '.###', '#..#', '#..#', '#..#', '.###']],
  e: [2, ['.##.', '#..#', '####', '#...', '.###']],
  f: [0, ['.##', '#..', '###', '#..', '#..', '#..', '#..']],
  g: [2, ['.###', '#..#', '#..#', '#..#', '.###', '...#', '.##.']],
  h: [0, ['#...', '#...', '###.', '#..#', '#..#', '#..#', '#..#']],
  i: [0, ['#', '.', '#', '#', '#', '#', '#']],
  j: [0, ['.#', '..', '.#', '.#', '.#', '.#', '.#', '.#', '#.']],
  k: [0, ['#...', '#...', '#..#', '#.#.', '##..', '#.#.', '#..#']],
  l: [0, ['#.', '#.', '#.', '#.', '#.', '#.', '.#']],
  m: [2, ['####.', '#.#.#', '#.#.#', '#.#.#', '#.#.#']],
  n: [2, ['###.', '#..#', '#..#', '#..#', '#..#']],
  o: [2, ['.##.', '#..#', '#..#', '#..#', '.##.']],
  p: [2, ['###.', '#..#', '#..#', '#..#', '###.', '#...', '#...']],
  q: [2, ['.###', '#..#', '#..#', '#..#', '.###', '...#', '...#']],
  r: [2, ['#.##', '##..', '#...', '#...', '#...']],
  s: [2, ['.###', '#...', '.##.', '...#', '###.']],
  t: [0, ['.#.', '.#.', '###', '.#.', '.#.', '.#.', '..#']],
  u: [2, ['#..#', '#..#', '#..#', '#..#', '.###']],
  v: [2, ['#...#', '#...#', '.#.#.', '.#.#.', '..#..']],
  w: [2, ['#...#', '#.#.#', '#.#.#', '#.#.#', '.#.#.']],
  x: [2, ['#..#', '#..#', '.##.', '#..#', '#..#']],
  y: [2, ['#..#', '#..#', '#..#', '#..#', '.###', '...#', '.##.']],
  z: [2, ['####', '..#.', '.#..', '#...', '####']],
  '{': [0, ['.##', '.#.', '.#.', '#..', '.#.', '.#.', '.##']],
  '|': [0, ['#', '#', '#', '#', '#', '#', '#', '#']],
  '}': [0, ['##.', '.#.', '.#.', '..#', '.#.', '.#.', '##.']],
  '~': [2, ['.#.#', '#.#.']],
  '·': [3, ['#']],
};

function fontSheet() {
  const chars = [...FONT_CHARS];
  const cv = new Canvas(FONT_CELL[0] * chars.length, FONT_CELL[1]);
  chars.forEach((ch, i) => {
    const glyph = G[ch];
    if (!glyph) throw new Error('font: no letter for ' + ch);
    const [top, rows] = glyph;
    if (rows[0].length > FONT_INK[0] || top + rows.length > FONT_INK[1]) throw new Error('font: ' + ch + ' is too big');
    if (rows.some((r) => r.length !== rows[0].length)) throw new Error('font: rows of ' + ch + ' differ');
    const ink = [];
    rows.forEach((r, y) => [...r].forEach((c, x) => { if (c === '#') ink.push([x, y + top]); }));
    const x0 = i * FONT_CELL[0] + 1, y0 = 1;
    // The outline first, all round, then the white on top of it.
    for (const [x, y] of ink) for (let dy = -1; dy <= 1; dy++) for (let dx = -1; dx <= 1; dx++) cv.set(x0 + x + dx, y0 + y + dy, P.k);
    for (const [x, y] of ink) cv.set(x0 + x, y0 + y, P.eyeW);
  });
  return cv;
}

// ---------------------------------------------------------------- frames
// A frame is FRAME x FRAME art pixels; the outer FRAME_MARGIN on each side stays as drawn, the middle
// stretches. Each look: [fill, lit edge (top and left), shaded edge (bottom and right), rivets].
const FRAME = 12;
const FRAME_MARGIN = 4;
const FRAMES = {
  panel: ['#262b44', '#5a6988', '#181425', true],
  window: ['#181425', '#3a4466', '#181425', true],
  card: ['#262b44', '#3a4466', '#181425', false],
  button: ['#3a4466', '#8b9bb4', '#262b44', false],
  button_hover: ['#5a6988', '#c0cbdc', '#3a4466', false],
  button_pressed: ['#262b44', '#181425', '#5a6988', false],
  button_off: ['#262b44', '#3a4466', '#262b44', false],
  go: ['#3e8948', '#63c74d', '#265c42', false],
  go_hover: ['#63c74d', '#ffffff', '#3e8948', false],
  on: ['#3a4466', '#fee761', '#f77622', false],
  danger: ['#a22633', '#e43b44', '#3e2731', false],
  danger_hover: ['#e43b44', '#f6757a', '#a22633', false],
  badge: ['#e43b44', '#f6757a', '#a22633', false],
  // Scrap metal plates (spec 09 §6, style 3): the menus' buttons, the main one green.
  plate: ['#5a6988', '#8b9bb4', '#3a4466', true],
  plate_hover: ['#8b9bb4', '#c0cbdc', '#5a6988', true],
  plate_pressed: ['#3a4466', '#262b44', '#5a6988', true],
  plate_go: ['#3e8948', '#63c74d', '#265c42', true],
  plate_go_hover: ['#63c74d', '#c0cbdc', '#3e8948', true],
};
const FRAME_NAMES = Object.keys(FRAMES);

function frame(cv, x0, y0, [fill, lit, shade, rivets]) {
  const last = FRAME - 1;
  for (let y = 0; y < FRAME; y++) for (let x = 0; x < FRAME; x++) {
    const corner = (x === 0 || x === last) && (y === 0 || y === last);
    if (corner) continue;
    let c = fill;
    if (x === 0 || y === 0 || x === last || y === last) c = P.k;
    else if (y === 1 || x === 1) c = lit;
    else if (y === last - 1 || x === last - 1) c = shade;
    cv.set(x0 + x, y0 + y, c);
  }
  // The inner corners round off too.
  cv.set(x0 + 1, y0 + 1, P.k); cv.set(x0 + last - 1, y0 + 1, P.k);
  cv.set(x0 + 1, y0 + last - 1, P.k); cv.set(x0 + last - 1, y0 + last - 1, P.k);
  if (rivets) for (const [x, y] of [[2, 2], [last - 3, 2], [2, last - 3], [last - 3, last - 3]]) {
    cv.set(x0 + x, y0 + y, '#8b9bb4'); cv.set(x0 + x + 1, y0 + y + 1, P.k);
    cv.set(x0 + x + 1, y0 + y, '#5a6988'); cv.set(x0 + x, y0 + y + 1, '#5a6988');
  }
}

// ---------------------------------------------------------------- icons
// 16 x 16 art pixels each, outlined.
const ICON = 16;
const ICON_NAMES = ['crew', 'tree', 'vehicles', 'diamond', 'statue', 'settings', 'home'];

// Puts a dark outline around everything drawn in the cell at (x0, y0).
function outline(cv, x0, y0, w, h) {
  const seen = (x, y) => { const c = cv.get(x0 + x, y0 + y); return c && x >= 0 && y >= 0 && x < w && y < h; };
  const add = [];
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
    if (seen(x, y)) continue;
    if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => seen(x + dx, y + dy))) add.push([x, y]);
  }
  for (const [x, y] of add) cv.set(x0 + x, y0 + y, P.k);
}

const ICONS = {
  // A raccoon's face, the crew's sign.
  crew(cv, x, y) {
    head(cv, x + 8, y + 10, 0.72, 0, P.metal);
    outline(cv, x, y, ICON, ICON);
  },
  // A round tree on a short trunk, with yellow fruit: the skill tree.
  tree(cv, x, y) {
    for (let yy = 10; yy <= 14; yy++) { cv.set(x + 7, y + yy, P.wood[1]); cv.set(x + 8, y + yy, P.wood[2]); }
    cv.set(x + 6, y + 14, P.wood[1]); cv.set(x + 9, y + 14, P.wood[1]);
    disc(cv, x + 8, y + 6, 5, P.green[2]);
    for (let yy = 1; yy <= 11; yy++) for (let xx = 2; xx <= 13; xx++) {
      const c = cv.get(x + xx, y + yy);
      if (c !== P.green[2]) continue;
      if (xx + yy < 10) cv.set(x + xx, y + yy, P.green[3]);
      else if (xx + yy > 17) cv.set(x + xx, y + yy, P.green[1]);
    }
    for (const [fx, fy] of [[6, 4], [10, 6], [7, 8]]) cv.set(x + fx, y + fy, P.yellow[3]);
    outline(cv, x, y, ICON, ICON);
  },
  // A small blue truck with a load of junk.
  vehicles(cv, x, y) {
    for (let yy = 6; yy <= 11; yy++) for (let xx = 10; xx <= 14; xx++) cv.set(x + xx, y + yy, yy === 6 ? P.blue[2] : P.blue[1]);
    for (let yy = 7; yy <= 8; yy++) for (let xx = 11; xx <= 13; xx++) cv.set(x + xx, y + yy, P.teal[3]);
    for (let yy = 8; yy <= 11; yy++) for (let xx = 1; xx <= 9; xx++) cv.set(x + xx, y + yy, yy === 8 ? P.metal[3] : P.metal[1]);
    for (const [jx, jy, c] of [[2, 6, P.red[2]], [3, 6, P.red[2]], [4, 5, P.yellow[2]], [5, 5, P.yellow[2]], [5, 6, P.yellow[1]],
      [6, 6, P.green[3]], [7, 6, P.green[2]], [4, 7, P.wood[2]], [3, 7, P.wood[2]], [2, 7, P.red[1]], [5, 7, P.wood[1]], [6, 7, P.green[2]], [7, 7, P.green[1]], [8, 7, P.metal[2]]]) cv.set(x + jx, y + jy, c);
    for (const wx of [4, 12]) {
      for (const [dx, dy] of [[-1, 0], [0, 0], [1, 0], [0, -1], [0, 1]]) cv.set(x + wx + dx, y + 12 + dy, P.metal[0]);
      cv.set(x + wx, y + 12, P.metal[2]);
    }
    outline(cv, x, y, ICON, ICON);
  },
  // The diamond the press makes.
  diamond(cv, x, y) {
    const cx = x + 8, cy = y + 8;
    for (let dy = -5; dy <= 5; dy++) {
      const wdt = Math.round(5 * (1 - Math.abs(dy) / 5.5));
      for (let dx = -wdt; dx <= wdt; dx++) {
        let c = dx < 0 ? P.teal[2] : P.teal[1];
        if (dy < -1 && dx < 0) c = P.teal[3];
        cv.set(cx + dx, cy + dy, c);
      }
    }
    cv.set(cx - 2, cy - 3, P.eyeW); cv.set(cx - 3, cy - 2, P.eyeW);
    outline(cv, x, y, ICON, ICON);
  },
  // A golden trophy: a statue of a find.
  statue(cv, x, y) {
    for (let yy = 2; yy <= 7; yy++) {
      const half = yy <= 5 ? 4 : 7 - yy + 1;
      for (let xx = -half; xx < half; xx++) cv.set(x + 8 + xx, y + yy, xx < -half + 2 ? P.yellow[3] : xx >= half - 1 ? P.yellow[1] : P.yellow[2]);
    }
    for (const side of [-1, 1]) { cv.set(x + 8 + side * 5 - (side < 0 ? 0 : 1), y + 3, P.yellow[1]); cv.set(x + 8 + side * 5 - (side < 0 ? 0 : 1), y + 4, P.yellow[1]); }
    for (let yy = 8; yy <= 10; yy++) { cv.set(x + 7, y + yy, P.yellow[2]); cv.set(x + 8, y + yy, P.yellow[1]); }
    for (let xx = 5; xx <= 10; xx++) { cv.set(x + xx, y + 11, P.wood[2]); cv.set(x + xx, y + 12, P.wood[1]); cv.set(x + xx, y + 13, P.wood[1]); }
    outline(cv, x, y, ICON, ICON);
  },
  // A cog: eight square teeth round a wheel with a hole in the middle.
  settings(cv, x, y) {
    for (let a = 0; a < 8; a++) {
      const ang = a * Math.PI / 4;
      const tx = Math.round(7.5 + Math.cos(ang) * 5.4), ty = Math.round(7.5 + Math.sin(ang) * 5.4);
      for (const [dx, dy] of [[0, 0], [1, 0], [0, 1], [1, 1]]) cv.set(x + tx + dx, y + ty + dy, P.metal[2]);
    }
    for (let yy = 0; yy < ICON; yy++) for (let xx = 0; xx < ICON; xx++) {
      if ((xx - 7.5) ** 2 + (yy - 7.5) ** 2 <= 19) cv.set(x + xx, y + yy, P.metal[2]);
    }
    for (let yy = 0; yy < ICON; yy++) for (let xx = 0; xx < ICON; xx++) {
      if (cv.get(x + xx, y + yy) !== P.metal[2]) continue;
      if (xx + yy > 17) cv.set(x + xx, y + yy, P.metal[1]);
      else if (xx + yy < 13) cv.set(x + xx, y + yy, P.metal[3]);
    }
    // The hole: no pixels, so the outline goes round its edge too.
    for (const [dx, dy] of [[7, 7], [8, 7], [7, 8], [8, 8]]) cv.px[(y + dy) * cv.w + x + dx] = null;
    outline(cv, x, y, ICON, ICON);
  },
  // A little house: a red roof, wooden walls and a dark door.
  home(cv, x, y) {
    for (let row = 0; row < 6; row++) {
      for (let xx = 7 - row; xx <= 8 + row; xx++) cv.set(x + xx, y + 2 + row, xx < 8 ? P.red[2] : P.red[1]);
    }
    for (let yy = 8; yy <= 13; yy++) {
      for (let xx = 4; xx <= 11; xx++) cv.set(x + xx, y + yy, xx < 8 ? P.wood[3] : P.wood[2]);
    }
    for (let yy = 10; yy <= 13; yy++) { cv.set(x + 7, y + yy, P.wood[0]); cv.set(x + 8, y + yy, P.wood[0]); }
    outline(cv, x, y, ICON, ICON);
  },
};

// ---------------------------------------------------------------- the skill tree's nodes
// NODE x NODE art pixels each, centred. White parts take the branch's colour in the game; dark ones
// stay dark. 0 bought: a full disc. 1 open: a ring round a dark middle. 2 still far: a dithered ring.
// 3, 4 can be bought: a ring that breathes (two sizes). 5 under the mouse: a white ring.
const NODE = 36;
const NODE_RADIUS = 14;
const NODE_PICTURES = 6;

function ringAt(cv, x0, y0, from, to, c, test = () => true) {
  const m = NODE / 2;
  for (let y = 0; y < NODE; y++) for (let x = 0; x < NODE; x++) {
    const d = Math.hypot(x + 0.5 - m, y + 0.5 - m);
    if (d >= from && d < to && test(x, y)) cv.set(x0 + x, y0 + y, c);
  }
}

function nodePicture(cv, x0, y0, i) {
  const r = NODE_RADIUS;
  if (i === 0) { ringAt(cv, x0, y0, 0, r + 1, P.k); ringAt(cv, x0, y0, 0, r, P.eyeW); return; }
  if (i === 1 || i === 2) {
    ringAt(cv, x0, y0, 0, r + 1, P.k);
    ringAt(cv, x0, y0, 0, r - 2, '#262b44');
    ringAt(cv, x0, y0, r - 2, r, P.eyeW, i === 2 ? (x, y) => (x + y) % 2 === 0 : undefined);
    return;
  }
  const at = i === 3 ? r + 2 : i === 4 ? r + 3 : r + 1;
  ringAt(cv, x0, y0, at - 1, at + 2, P.k);
  ringAt(cv, x0, y0, at, at + 1, P.eyeW);
}

function nodesSheet() {
  const cv = new Canvas(NODE * NODE_PICTURES, NODE);
  for (let i = 0; i < NODE_PICTURES; i++) nodePicture(cv, i * NODE, 0, i);
  return blowUp(cv, UI_SCALE);
}

// ---------------------------------------------------------------- blow up and the sheets
function blowUp(cv, n) {
  const big = new Canvas(cv.w * n, cv.h * n);
  for (let y = 0; y < big.h; y++) for (let x = 0; x < big.w; x++) big.set(x, y, cv.get(Math.floor(x / n), Math.floor(y / n)));
  return big;
}

function framesSheet() {
  const cv = new Canvas(FRAME * FRAME_NAMES.length, FRAME);
  FRAME_NAMES.forEach((name, i) => frame(cv, i * FRAME, 0, FRAMES[name]));
  return blowUp(cv, UI_SCALE);
}

function iconsSheet() {
  const cv = new Canvas(ICON * ICON_NAMES.length, ICON);
  ICON_NAMES.forEach((name, i) => {
    const cell = new Canvas(ICON, ICON);
    ICONS[name](cell, 0, 0);
    cv.paste(cell, i * ICON, 0);
  });
  return blowUp(cv, UI_SCALE);
}

module.exports = {
  sheets: { font: fontSheet, frames: framesSheet, icons: iconsSheet, nodes: nodesSheet },
  FONT_CHARS, FONT_CELL, FONT_ASCENT, SPACE_WIDTH, FRAME, FRAME_MARGIN, FRAME_NAMES, ICON, ICON_NAMES, UI_SCALE,
  NODE, NODE_RADIUS, NODE_PICTURES,
};
