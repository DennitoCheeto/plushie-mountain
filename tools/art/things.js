// The things of the junk mountain (spec 05 §8): about 30 kinds of junk, the finds, the heavy things and
// the grandfather clock, plus the sparkle over a find and the shade table the game darkens them with.
// Every picture is drawn in its own colours, lit from the top left; the game makes deeper ones darker.
'use strict';
const { ENDESGA_32, P, Canvas, bay, sprite, disc } = require('./pixels');

// ---------------------------------------------------------------- helpers
const W = P.code;
const WOOD = P.wood, METAL = P.metal, RED = P.red, GOLD = P.yellow, GREEN = P.green;
const WHITE = [P.metal[1], P.metal[2], P.metal[3], P.eyeW];
const LEATHER = ['#3e2731', '#733e39', '#be4a2f', '#d77643'];

function rect(cv, x, y, w, h, c) { for (let yy = y; yy < y + h; yy++) for (let xx = x; xx < x + w; xx++) cv.set(xx, yy, c); }
function hline(cv, x0, x1, y, c) { for (let x = x0; x <= x1; x++) cv.set(x, y, c); }
function vline(cv, x, y0, y1, c) { for (let y = y0; y <= y1; y++) cv.set(x, y, c); }
// A box with an outline, lit from the top left: ramp is dark -> light (4 colours).
function box(cv, x, y, w, h, ramp) {
  rect(cv, x, y, w, h, P.k);
  rect(cv, x + 1, y + 1, w - 2, h - 2, ramp[2]);
  hline(cv, x + 1, x + w - 2, y + 1, ramp[3]);
  vline(cv, x + 1, y + 1, y + h - 3, ramp[3]);
  hline(cv, x + 2, x + w - 2, y + h - 2, ramp[1]);
  vline(cv, x + w - 2, y + 2, y + h - 2, ramp[1]);
}
// A picture of its own size, drawn by `draw` or from rows of colour codes.
function pic(w, h, draw) { const cv = new Canvas(w, h); draw(cv); return cv; }
function grid(rows) { return pic(rows[0].length, rows.length, (cv) => sprite(cv, rows, 0, 0)); }
// A round thing: `colour(x, y, light)` picks each inside pixel; light is 0 (dark) .. 3 (lit, top left).
function round(w, h, colour) {
  return pic(w, h, (cv) => {
    const cx = (w - 1) / 2, cy = (h - 1) / 2, rx = w / 2 - 0.5, ry = h / 2 - 0.5;
    const inside = (x, y) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 <= 1.05;
    for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
      if (!inside(x, y)) continue;
      const edge = !inside(x - 1, y) || !inside(x + 1, y) || !inside(x, y - 1) || !inside(x, y + 1);
      if (edge) { cv.set(x, y, P.k); continue; }
      const nx = (x - cx) / rx, ny = (y - cy) / ry;
      const light = Math.max(0, Math.min(3, Math.floor((-nx * 0.55 - ny * 0.6 + 0.75) * 2.2 + (bay(x, y) - 0.5) * 0.7)));
      cv.set(x, y, colour(x, y, light, nx, ny));
    }
  });
}

// ---------------------------------------------------------------- soft junk
const SOFT = {
  sock: () => grid(['.kkkk...', '.kXXk...', '.kLKk...', '.kXXk...', '.kLKk...', '.kKKkkk.', 'kLKKKKJk', 'kKKKKJJk', '.kkkkkk.']),
  shoe: () => grid(['.kkkk.......', 'kONNNk......', 'kNkNkNkk....', 'kNNkNkNNkk..', 'kNNNNNNNNNk.', 'kONNNNNNNMMk', 'kDDDDDDDDDCk', '.kkkkkkkkkk.']),
  teddy: () => grid(['.kk....kk.', 'krsk..ksrk', '.ksskkssk.', 'ktssssssrk', 'kspsssspsk', 'kssXXXXssk', '.kssXnXsk.', 'kksssssskk', 'ktsssssrrk', '.kkk..kkk.']),
  duck: () => grid(['..kkkk....', '.kHHGGk...', '.kHpGGk...', 'kUUkGGkkk.', '.kkGGGGGGk', '.kHGGGGGFk', '.kGGGGGFFk', '..kkkkkkk.']),
  yarn: () => {
    const cv = round(9, 9, (x, y, l) => [P.purple[1], P.purple[2], P.purple[2], P.purple[3]][l]);
    // The wound thread: light diagonal strands, and a loose end.
    for (const [x, y] of [[2, 3], [3, 2], [4, 1], [2, 5], [3, 4], [4, 3], [5, 2], [3, 6], [4, 5], [5, 4], [6, 3]]) if (cv.get(x, y) !== P.k) cv.set(x, y, (x + y) % 2 ? P.purple[3] : P.purple[2]);
    const out = new Canvas(10, 10); out.paste(cv, 0, 0); out.set(8, 8, P.purple[2]); out.set(9, 9, P.purple[2]);
    return out;
  },
  hat: () => grid(['....kk....', '...kXXk...', '..kk66kk..', '.k776665k.', 'k77666655k', 'k76666555k', 'kkkkkkkkkk', 'kXXXXXXttk', '.kkkkkkkk.']),
  cushion: () => grid(['.kkkkkkkkkk.', 'kSSRRRRRRRQk', 'kSRRRRRRRRQk', 'kRRRRkRRRRQk', 'kRRRRRRRRQQk', 'kRRRRRRRQQQk', '.kkkkkkkkkk.']),
  ball: () => grid(['..kkkkk..', '.kDDKKNk.', 'kDwDKKNNk', 'kDDDKKNNk', 'kCDDKKNMk', 'kCCDKJNMk', 'kCCCJJMMk', '.kCCJJMk.', '..kkkkk..']),
  tyre: () => pic(13, 13, (cv) => {
    for (let y = 0; y < 13; y++) for (let x = 0; x < 13; x++) {
      const dx = x - 6, dy = y - 6, d = Math.hypot(dx, dy), a = Math.atan2(dy, dx);
      if (d > 6.6) continue;
      const lit = -dx - dy > 2;
      if (d > 5.9) cv.set(x, y, P.k);
      else if (d > 3.3) cv.set(x, y, Math.round(a * 4) % 2 === 0 && d > 4.9 ? P.k : lit ? P.ui[2] : P.ui[1]);
      else if (d > 2.4) cv.set(x, y, P.k);
      else if (d > 1.2) cv.set(x, y, lit ? METAL[3] : METAL[2]);
      else cv.set(x, y, METAL[0]);
    }
  }),
  bag: () => grid(['....kk....', '...kBBk...', '....kk....', '..kk11kk..', '.k1BB111k.', 'k1BB11111k', 'k1B111111k', 'k11111111k', '.k111111k.', '..kkkkkk..']),
};

// ---------------------------------------------------------------- wooden junk
const WOODEN = {
  box: () => pic(12, 10, (cv) => {
    box(cv, 0, 0, 12, 10, WOOD);
    hline(cv, 1, 10, 3, WOOD[1]);
    for (let y = 1; y <= 3; y++) { cv.set(5, y, METAL[2]); cv.set(6, y, METAL[3]); }
    cv.set(8, 6, RED[1]); cv.set(9, 6, RED[2]); cv.set(8, 7, RED[1]);
  }),
  crate: () => pic(12, 11, (cv) => {
    box(cv, 0, 0, 12, 11, WOOD);
    for (const y of [3, 6]) hline(cv, 2, 9, y, WOOD[1]);
    for (let i = 0; i < 8; i++) cv.set(2 + i, 8 - Math.round(i * 0.85), WOOD[3]);
    for (const [x, y] of [[2, 2], [9, 2], [2, 8], [9, 8]]) cv.set(x, y, METAL[1]);
  }),
  book: () => grid(['kkkkkkkkkkk', 'kLKKKKKKKJk', 'kKKKHHKKKJk', 'kKKKKKKKKJk', 'kJJJJJJJJIk', 'kXXXXXXXXtk', 'kkkkkkkkkkk']),
  books: () => pic(13, 12, (cv) => {
    const one = (x, y, w, ramp) => { box(cv, x, y, w, 4, ramp); hline(cv, x + w - 3, x + w - 2, y + 1, P.code.X); hline(cv, x + w - 3, x + w - 2, y + 2, P.code.t); };
    one(1, 0, 11, GREEN); one(0, 4, 12, [P.code.M, P.code.M, P.code.N, P.code.O]);
    one(1, 8, 12, P.purple);
    cv.set(4, 1, GOLD[3]); cv.set(5, 1, GOLD[3]); cv.set(3, 9, GOLD[3]);
  }),
  chair: () => grid(['kkk.......', 'ktk.......', 'ksk.......', 'ktk.......', 'ksk.......', 'ksk.......', 'kskkkkkkkk', 'ktttttttsk', 'krrrrrrrrk', 'kkkkkkkkkk', 'ksk....ksk', 'ksk....ksk', 'kkk....kkk']),
  drawer: () => pic(12, 11, (cv) => {
    box(cv, 0, 0, 12, 11, P.purple);
    hline(cv, 1, 10, 5, P.k);
    for (const y of [2, 7]) { cv.set(5, y, P.k); cv.set(6, y, P.k); cv.set(5, y + 1, GOLD[3]); cv.set(6, y + 1, GOLD[2]); }
  }),
  frame: () => pic(12, 10, (cv) => {
    box(cv, 0, 0, 12, 10, GOLD);
    rect(cv, 2, 2, 8, 6, P.k);
    rect(cv, 3, 3, 6, 4, P.code.O);
    hline(cv, 3, 8, 5, P.code.N);
    for (let x = 3; x <= 8; x++) cv.set(x, 6 - (x > 4 && x < 8 ? 1 : 0), GREEN[3]);
    hline(cv, 3, 8, 6, GREEN[2]);
    cv.set(7, 3, GOLD[3]);
  }),
  guitar: () => grid(['.kkkk..........', 'kVVVVkkk.....kk', 'kVVVVVVVkkkkkrk', 'kVkkVVVVrrrrrsk', 'kVkkVVVUkkkkkrk', 'kUUUUUUUk....kk', '.kkkkkkk.......']),
  barrel: () => pic(10, 12, (cv) => {
    for (let y = 0; y < 12; y++) {
      const half = 3.6 + Math.sin((y / 11) * Math.PI) * 1.2, left = Math.round(4.5 - half), right = Math.round(4.5 + half);
      for (let x = left; x <= right; x++) {
        const edge = x === left || x === right || y === 0 || y === 11;
        const t = (x - left) / (right - left);
        cv.set(x, y, edge ? P.k : y === 2 || y === 9 ? (t < 0.4 ? METAL[2] : METAL[1]) : t < 0.25 ? WOOD[3] : t < 0.7 ? WOOD[2] : WOOD[1]);
      }
    }
    hline(cv, 2, 7, 1, WOOD[3]);
  }),
  birdhouse: () => grid(['....k....', '...kJk...', '..kKKJk..', '.kKKKKJk.', 'kKKKKKKJk', 'kkkkkkkkk', '.ktsssrk.', '.kskksrk.', '.kskksrk.', '.ksssrrk.', '.kkkkkkk.']),
};

// ---------------------------------------------------------------- metal junk
const METALLIC = {
  fridge: () => pic(10, 14, (cv) => {
    box(cv, 0, 0, 10, 14, WHITE);
    hline(cv, 1, 8, 5, P.k);
    vline(cv, 7, 2, 3, P.k); vline(cv, 7, 7, 10, P.k);
    cv.set(3, 2, RED[2]); cv.set(4, 8, GOLD[2]); cv.set(3, 9, P.code.N);
  }),
  tv: () => pic(13, 13, (cv) => {
    for (let i = 0; i < 3; i++) { cv.set(5 - i, 2 - i, P.k); cv.set(7 + i, 2 - i, P.k); }
    box(cv, 0, 3, 13, 10, WOOD);
    rect(cv, 2, 5, 7, 6, P.k);
    rect(cv, 3, 6, 5, 4, P.ui[2]);
    cv.set(3, 6, METAL[3]); cv.set(4, 6, METAL[2]); cv.set(3, 7, METAL[2]);
    for (const y of [6, 9]) { cv.set(10, y, P.k); cv.set(10, y - 1, METAL[3]); }
  }),
  drum: () => pic(10, 13, (cv) => {
    for (let y = 0; y < 13; y++) for (let x = 0; x < 10; x++) {
      const edge = x === 0 || x === 9 || y === 0 || y === 12;
      cv.set(x, y, edge ? P.k : y === 1 ? GREEN[3] : y === 4 || y === 8 ? GREEN[0] : x < 3 ? GREEN[3] : x < 6 ? GREEN[2] : GREEN[1]);
    }
    for (const [x, y] of [[6, 6], [7, 6], [7, 7], [3, 10], [2, 10]]) cv.set(x, y, bay(x, y) < 0.5 ? WOOD[1] : '#be4a2f');
  }),
  can: () => grid(['.kkkkk.', 'kDDDDBk', 'kBCCCAk', 'kKKLKJk', 'kLKKKJk', 'kKKKKJk', 'kCDDBAk', 'kBCCBAk', '.kkkkk.']),
  mug: () => grid(['kkkkkkk..', 'krrrrrk..', 'kDwDDCkkk', 'kDDKKCk.k', 'kDDKCCk.k', 'kDDDCCkkk', 'kCCCCBk..', '.kkkkk...']),
  washer: () => pic(12, 13, (cv) => {
    box(cv, 0, 0, 12, 13, WHITE);
    hline(cv, 1, 10, 3, P.k);
    cv.set(8, 2, RED[2]); cv.set(9, 2, P.k); cv.set(2, 2, METAL[1]); cv.set(3, 2, METAL[1]);
    disc(cv, 6, 8, 3, P.k); disc(cv, 6, 8, 2, P.code.N);
    cv.set(5, 7, P.code.O); cv.set(6, 7, P.code.O); cv.set(5, 8, P.eyeW);
  }),
  toaster: () => pic(12, 12, (cv) => {
    for (const x of [3, 7]) { rect(cv, x - 1, 0, 4, 4, P.k); cv.set(x, 1, WOOD[3]); cv.set(x + 1, 1, WOOD[3]); cv.set(x, 2, WOOD[2]); cv.set(x + 1, 2, WOOD[2]); }
    box(cv, 0, 3, 12, 9, METAL);
    for (const x of [3, 4, 7, 8]) cv.set(x, 3, P.k);
    rect(cv, 10, 6, 2, 2, P.k);
    hline(cv, 2, 9, 9, METAL[1]);
  }),
  radio: () => pic(13, 12, (cv) => {
    for (let i = 0; i < 4; i++) cv.set(9 + i, 3 - i, P.k);
    box(cv, 0, 3, 13, 9, RED);
    for (let y = 5; y <= 9; y++) for (let x = 2; x <= 6; x++) cv.set(x, y, (x + y) % 2 ? P.k : RED[0]);
    rect(cv, 8, 5, 3, 2, GOLD[3]); cv.set(10, 6, GOLD[2]);
    cv.set(9, 8, P.k); cv.set(9, 9, METAL[3]);
  }),
  car: () => grid(['...kkkkk....', '..kOOkOOk...', '.kOOOkOOOk..', 'kNNNNNNNNNNk', 'kHNNNNNNNNMk', 'kNNNNNNNNMMk', 'kMkkkMMMkkkk', '.kBCk..kBCk.', '..kk....kk..']),
  lamp: () => grid(['..kkkk....', '.kSSSRk...', 'kSRRRRQk..', 'kkkkkkkk..', '..kHHk....', '...kAk....', '....kAk...', '.....kAk..', '....kAk...', '...kAk....', '.kkkkkkk..', '.kCDDCBk..', '.kkkkkkk..']),
};

// The 30 junk pictures in sheet order (mirrored in PixelArt.THING_PICTURES).
const JUNK = { ...SOFT, ...WOODEN, ...METALLIC };

// ---------------------------------------------------------------- finds: bright, wanted things
const FINDS = {
  find_shoe: () => grid(['.kkkk.......', 'kLKKKk......', 'kKwKwKkk....', 'kKKwKwKKkk..', 'kKKKKKKKKKk.', 'kLKKKKKKKJJk', 'kwwwwwwwwwDk', '.kkkkkkkkkk.']),
  find_odd_sock: () => grid(['.kkkk...', '.kKKk...', '.kGGk...', '.kSSk...', '.kNNk...', '.k33kkk.', 'kKKKKKKk', 'kGGGGSSk', '.kkkkkk.']),
  find_duck: () => grid(['..k.k.k...', '..kHkHk...', '..kkkkk...', '.kHHGGk...', '.kHpG!k...', 'kUUkGGkkk.', '.kkGGGGGGk', '.kHGGGGGFk', '.kGGGGGFFk', '..kkkkkkk.']),
  find_remote: () => grid(['.kkkkk.', 'kBCCCAk', 'kCKBNAk', 'kBBBBAk', 'kBHBSAk', 'kBBBBAk', 'kBkBkAk', 'kBBBBAk', 'kBkBkAk', 'kAAAAAk', '.kkkkk.']),
  find_gnome: () => grid(['...k....', '..kKk...', '..kKKk..', '.kKKKJk.', '.kkkkkk.', '.kXpXpk.', 'kwwXXwwk', 'kwwwwwwk', 'kNwwwwMk', 'kNNwwNMk', '.kNNNMk.', '.kkkkkk.']),
  find_umbrella: () => grid(['.....kk.....', '...kkLKkk...', '..kLKKKKJk..', '.kLKKKKKKJk.', 'kLKKKKKKKKJk', 'kkJkkJkkJkkk', '.....kD.....', '.....kD.....', '.....kD.....', '...k.kD.....', '...kkDk.....']),
  find_glove: () => grid(['..k.k.k..', '.kGkGkGk.', '.kGkGkGkk', '.kGkGkGkG', 'kkGGGGGkG', 'kGkGGGGGk', 'kGGGGGGFk', '.kGGGGFk.', '.kHHHHHk.', '.kkkkkkk.']),
  find_earring: () => grid(['...k...', '..kGk..', '...k...', '.kkkkk.', 'kGk.kFk', 'kGk.kFk', 'kHGkGFk', '.kGkFk.', '.kghik.', '..kkk..']),
  find_toothbrush: () => grid(['.kkkkk.......', 'kwkwkwk......', 'kwwwwwkkkkkkk', 'k77777777766k', 'kkkkkkkkkkkk.']),
  find_trophy: () => grid(['.kkkkkkk.', 'kkHHHGGkk', 'kHkHGGkGk', 'kHkGGGkFk', '.kkGGFkk.', '..kGGFk..', '...kFk...', '...kGk...', '..kkkkk..', '.kHGGGFk.', '.kkkkkkk.']),
  find_glasses: () => grid(['.kkkk..kkkk.', 'kOOwOkkOOwOk', 'kNOOOk.kNOOk', 'kNNNOk.kNNOk', '.kkkk...kkk.']),
  find_mug: () => grid(['kkkkkkk..', 'krrrrrk..', 'k77777kkk', 'k7HH76k.k', 'k6HH66k.k', 'k66666kkk', 'k55555k..', '.kkkkk...']),
  find_skate: () => grid(['.kkkk......', '.kLKk......', '.kKKk......', '.kKKkkkk...', '.kLKKKKKkk.', '.kKKKKKKKJk', 'kkkkkkkkkkk', 'kDDDDDDDDCk', 'kkkkkkkkkkk', '.kGk...kGk.', '.kkk...kkk.']),
  find_die: () => grid(['kkkkkkkk', 'kwwwwwDk', 'kwkwwwDk', 'kwwwwwDk', 'kwwkwwDk', 'kwwwwkCk', 'kDDDDCCk', 'kkkkkkkk']),
};

// ---------------------------------------------------------------- heavy things and the clock
const HEAVY = {
  suitcase: () => pic(22, 17, (cv) => {
    // The handle: a metal loop with a hole.
    hline(cv, 7, 14, 0, P.k); hline(cv, 8, 13, 1, METAL[2]); cv.set(7, 1, P.k); cv.set(14, 1, P.k);
    for (const x of [7, 14]) cv.set(x, 2, P.k);
    cv.set(8, 2, METAL[2]); cv.set(13, 2, METAL[1]); cv.set(9, 2, P.k); cv.set(12, 2, P.k);
    box(cv, 0, 3, 22, 14, LEATHER);
    for (const x of [5, 15]) { vline(cv, x, 4, 15, WOOD[1]); vline(cv, x + 1, 4, 15, WOOD[0]); cv.set(x, 6, GOLD[3]); cv.set(x + 1, 6, GOLD[2]); }
    hline(cv, 1, 20, 9, P.k);
    for (const [x, y] of [[1, 4], [20, 4], [1, 15], [20, 15]]) cv.set(x, y, METAL[3]);
    // A travel sticker.
    rect(cv, 9, 11, 4, 3, P.code.O); cv.set(10, 12, P.eyeW); cv.set(12, 13, P.code.N);
  }),
  armchair: () => pic(22, 19, (cv) => {
    const velvet = RED;
    box(cv, 3, 0, 16, 11, velvet);
    for (const x of [8, 13]) cv.set(x, 5, velvet[0]);
    box(cv, 0, 6, 6, 9, velvet); box(cv, 16, 6, 6, 9, velvet);
    box(cv, 5, 10, 12, 5, velvet);
    box(cv, 0, 14, 22, 3, [velvet[0], velvet[0], velvet[1], velvet[2]]);
    for (const x of [1, 19]) { rect(cv, x, 17, 2, 2, P.k); cv.set(x + 1, 17, WOOD[2]); }
  }),
};
function clock() {
  return pic(14, 40, (cv) => {
    // Crown with a brass finial.
    cv.set(6, 0, P.k); cv.set(7, 0, P.k); cv.set(6, 1, GOLD[3]); cv.set(7, 1, GOLD[2]);
    for (let y = 2; y < 5; y++) { const half = [3, 5, 6][y - 2]; for (let x = 7 - half; x < 7 + half; x++) cv.set(x, y, x === 7 - half || x === 6 + half || y === 2 ? P.k : x < 7 ? WOOD[3] : WOOD[2]); }
    // Hood with the round face.
    box(cv, 0, 4, 14, 13, WOOD);
    disc(cv, 7, 10, 5, GOLD[2]); disc(cv, 7, 10, 4, P.code.X);
    cv.set(5, 8, GOLD[3]); cv.set(6, 7, GOLD[3]);
    for (const [x, y] of [[7, 7], [7, 13], [4, 10], [10, 10]]) cv.set(x, y, WOOD[1]);
    vline(cv, 7, 8, 10, P.k); hline(cv, 7, 9, 10, P.k);
    // The long case with its window, the pendulum behind it.
    box(cv, 2, 16, 10, 18, WOOD);
    rect(cv, 4, 18, 6, 13, P.k); rect(cv, 5, 19, 4, 11, WOOD[0]);
    vline(cv, 7, 19, 26, GOLD[2]); disc(cv, 7, 27, 2, GOLD[1]); disc(cv, 7, 27, 1, GOLD[3]);
    cv.set(5, 19, METAL[1]); cv.set(5, 20, METAL[1]);
    // Foot.
    box(cv, 0, 33, 14, 5, WOOD);
    for (const x of [1, 11]) { rect(cv, x, 38, 2, 2, P.k); cv.set(x + 1, 38, WOOD[1]); }
  });
}

// ---------------------------------------------------------------- sheets
const THING_CELL = 16, HEAVY_CELL = 24, CLOCK_CELL = [16, 40];

// Pastes a picture centred in a cell.
function centred(cv, one, x0, y0, w, h) { cv.paste(one, x0 + Math.floor((w - one.w) / 2), y0 + Math.floor((h - one.h) / 2)); }

// One cell per picture, in one row: the junk first, then the finds.
function thingsSheet() {
  const all = [...Object.values(JUNK), ...Object.values(FINDS)];
  const cv = new Canvas(THING_CELL * all.length, THING_CELL);
  all.forEach((draw, i) => {
    const one = draw();
    if (one.w > THING_CELL || one.h > THING_CELL) throw new Error(`thing ${i} is bigger than its cell`);
    centred(cv, one, i * THING_CELL, 0, THING_CELL, THING_CELL);
  });
  return cv;
}
// The heavy things stand on the bottom of their cells.
function heavySheet() {
  const all = Object.values(HEAVY);
  const cv = new Canvas(HEAVY_CELL * all.length, HEAVY_CELL);
  all.forEach((draw, i) => { const one = draw(); cv.paste(one, i * HEAVY_CELL + Math.floor((HEAVY_CELL - one.w) / 2), HEAVY_CELL - one.h); });
  return cv;
}
function clockSheet() {
  const cv = new Canvas(...CLOCK_CELL);
  const one = clock();
  cv.paste(one, Math.floor((CLOCK_CELL[0] - one.w) / 2), CLOCK_CELL[1] - one.h);
  return cv;
}
// The twinkle over a find: dot, small cross, star, small cross (7x7 frames).
function sparkleSheet() {
  const cv = new Canvas(44, 11);
  // A star `r` pixels long each way: white, its tips gold, a black edge so that it shows on any junk.
  const star = (frame, r) => {
    const mid = frame * 11 + 5, body = [[0, 0]];
    for (let i = 1; i <= r; i++) body.push([i, 0], [-i, 0], [0, i], [0, -i]);
    if (r > 3) body.push([1, 1], [-1, 1], [1, -1], [-1, -1]);
    for (const [x, y] of body) for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) if (Math.abs(x + a) < 6 && Math.abs(y + b) < 6) cv.set(mid + x + a, 5 + y + b, P.k);
    for (const [x, y] of body) cv.set(mid + x, 5 + y, Math.abs(x) + Math.abs(y) === r && r > 1 ? GOLD[3] : P.eyeW);
  };
  [1, 2, 4, 2].forEach((r, frame) => star(frame, r));
  return cv;
}
// The inside of the mountain between and behind the things: a tile of junk two and three steps darker
// on the darkest colour, that repeats both ways. Things drawn over it then look packed, not spaced out.
const PILE = 80;
function pileSheet() {
  const cv = new Canvas(PILE, PILE);
  for (let i = 0; i < cv.px.length; i++) cv.px[i] = P.k;
  let s = 17;
  const rnd = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; };
  const pictures = Object.values(JUNK);
  for (let i = 0; i < 70; i++) {
    const one = pictures[Math.floor(rnd() * pictures.length)]();
    const x0 = Math.floor(rnd() * PILE), y0 = Math.floor(rnd() * PILE), shade = rnd() < 0.3 ? -2 : -3;
    // Pasted at every wrapped position, so the tile repeats without a seam.
    for (const dx of [0, -PILE]) for (const dy of [0, -PILE]) cv.paste(one, x0 + dx, y0 + dy, shade);
  }
  return cv;
}
// How the game darkens a thing that lies deeper (spec 05 §8): column i is palette colour i; row n is
// that colour n steps darker in its ramp. Row 0 is the colour itself.
const SHADE_STEPS = 5;
// Where the ramps would make a colour lighter: vivid red goes to the darkest red, not to dull purple.
const DARKER = { '#ff0044': '#3e2731' };
function shadesSheet() {
  const cv = new Canvas(ENDESGA_32.length, SHADE_STEPS);
  ENDESGA_32.forEach((c, i) => {
    let shade = c;
    for (let n = 0; n < SHADE_STEPS; n++) { cv.set(i, n, shade); shade = DARKER[shade] || P.down[shade] || darkest(shade); }
  });
  return cv;
}
// A colour that is in no ramp gets the nearest darker one by brightness, else the darkest.
function darkest(c) {
  const lum = (h) => { const v = [1, 3, 5].map((o) => parseInt(h.slice(o, o + 2), 16)); return v[0] * 0.3 + v[1] * 0.59 + v[2] * 0.11; };
  const below = ENDESGA_32.filter((o) => lum(o) < lum(c)).sort((a, b) => lum(b) - lum(a));
  return below[0] || P.k;
}

module.exports = {
  sheets: { things: thingsSheet, pile: pileSheet, heavy: heavySheet, clock: clockSheet, sparkle: sparkleSheet, shades: shadesSheet },
  names: { junk: Object.keys(JUNK), finds: Object.keys(FINDS), heavy: Object.keys(HEAVY) },
  JUNK,
};
