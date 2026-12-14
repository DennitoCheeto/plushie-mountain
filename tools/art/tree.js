// The skill tree's pictures (spec 06 §8). Mirrored in src/art/pixel_art.gd (TREE_ICON*, MILESTONE*,
// BIG_NODE*).
//
// - tree_icons.png: a TREE_ICON-square icon per name of TREE_ICON_NAMES, showing what a node gives (the
//   tool, the building, the belt). Row 0 in colour, row 1 the same as a flat dark silhouette (a node
//   that is still far). A node names its icon in data/skill_tree.tres (`icon`).
// - milestones.png: a MILESTONE-square picture per name of MILESTONE_NAMES, what a big step opens (the
//   bear, the golem, the lift), made of the game's own sprites and cut round to fit inside a big node.
//   Row 1 again the silhouettes.
// - big_nodes.png: the big node of a milestone, BIG_NODE square, like the small ones of ui.js (white
//   takes the branch's colour), plus its gold frame, which keeps its own colours.
// All three are blown up UI_SCALE times, like the rest of the screen.
'use strict';
const { P, Canvas, sprite } = require('./pixels');
const { raccoonCell } = require('./crew');
const big = require('./big').sheets;
const pit = require('./pit').sheets;
const { UI_SCALE } = require('./ui');

const SILHOUETTE = '#3a4466';

// Puts a dark outline round everything drawn in a w x h canvas.
function outline(cv) {
  const add = [];
  for (let y = 0; y < cv.h; y++) for (let x = 0; x < cv.w; x++) {
    if (cv.get(x, y)) continue;
    if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(([dx, dy]) => cv.get(x + dx, y + dy))) add.push([x, y]);
  }
  for (const [x, y] of add) cv.set(x, y, P.k);
}

// Every drawn pixel in one flat dark colour.
function silhouette(cv) {
  const out = new Canvas(cv.w, cv.h);
  for (let y = 0; y < cv.h; y++) for (let x = 0; x < cv.w; x++) if (cv.get(x, y)) out.set(x, y, SILHOUETTE);
  return out;
}

function blowUp(cv, n) {
  const out = new Canvas(cv.w * n, cv.h * n);
  for (let y = 0; y < out.h; y++) for (let x = 0; x < out.w; x++) out.set(x, y, cv.get(Math.floor(x / n), Math.floor(y / n)));
  return out;
}

// ---------------------------------------------------------------- small icons
// 16 x 16, outlined; the drawing itself at most 14 x 14 (rows may be ragged: the rest is empty), centred.
const TREE_ICON = 16;

// A circle of pixels from `from` to `to` round the middle of the icon.
function ring(cv, from, to, c, test = () => true) {
  const m = TREE_ICON / 2;
  for (let y = 0; y < TREE_ICON; y++) for (let x = 0; x < TREE_ICON; x++) {
    const d = Math.hypot(x + 0.5 - m, y + 0.5 - m);
    if (d >= from && d < to && test(x, y)) cv.set(x, y, c);
  }
}

const ICONS = {
  // The camp: a camp fire on its logs.
  campfire: [
    '......G',
    '.....GH',
    '.....GHG..G',
    '....GHHG.GH',
    '....FGHHGGH',
    '...FGHwHHGG',
    '...FGHwwHGF',
    '..FGGHHHHGF',
    '..FFGGGGGGF',
    '...FFFFFFF',
    '.srtsrtsrtsr',
    'srtsrqsrtsrts',
  ],
  // More dens: the bathtub den, a blanket over its rim.
  den: [
    '.B',
    'BCB',
    '.B',
    'DDDDDDDDDDDD',
    'CKKLKKLKKLKD',
    'CDDDDDDDDDDC',
    '.CDDDDDDDDC',
    '.BCCCCCCCCB',
    '..BBBBBBBB',
    '..A......A',
    '.AA......AA',
  ],
  // Trash-can bunks: a dented trash can with its lid, eyes in the dark gap.
  bunks: [
    '....CDDC',
    '.BCDDDDDDCB',
    '.BBBBBBBBBB',
    '..kwkkkwk',
    '..BCBDBCB',
    '..BCBDBCB',
    '..BCBDBCB',
    '..BCBDBCB',
    '..BCBDBCB',
    '..BCBDBCB',
    '..ABBBBBA',
  ],
  // Fridge tower: an old fridge, two doors.
  fridge: [
    '87777777',
    '8888887B',
    '8888886B',
    '8888886B',
    '7777777B',
    '8888887B',
    '8888886B',
    '8888886B',
    '8888887B',
    '8888887B',
    '8888887B',
    '7777777B',
    '.A....A',
  ],
  // Car crusher: a heavy block coming down on a flat red car.
  crusher: [
    '.....AA',
    '.....BB',
    '..BBBBBBBB',
    '..BCCCCCCB',
    '..BCDDDDCB',
    '..BBBBBBBB',
    '',
    '.JKKKKKKKKJ',
    'JKLLKKKLLKKJ',
    '.AB......BA',
  ],
  // Sorting table: three neat piles on a table.
  table: [
    '..KK..GG..SS',
    '.KKJ.GGF.SSR',
    'tttttttttttt',
    'ssssssssssss',
    '.r........r',
    '.r........r',
    '.r........r',
    '.q........q',
  ],
  // Boiler furnace: a round tank, a fire door and flames under it.
  boiler: [
    '......BB',
    '......BC',
    '..BBBBBCBB',
    '.BCDDDDDDCB',
    '.BCDCCCCDCB',
    '.BCCKKKKCCB',
    '.BCCKGGKCCB',
    '.BCCKKKKCCB',
    '.BBCCCCCCBB',
    '..BBBBBBBB',
    '..FGHGFGHF',
  ],
  // Quick builders: a hammer, swung.
  hammer: [
    '......BCCB',
    '.....BCDDCB',
    '....BCDCBCB',
    '.....BrBB',
    '....rs',
    '...rs',
    '..rs',
    '.rs',
    'rs',
  ],
  // Big mallets.
  mallet: [
    '.CrsssssrC',
    'CDsttttssDC',
    'CDsttttssDC',
    'CDsssssssDC',
    'CBrrrrrrrBC',
    '.....s',
    '.....s',
    '.....s',
    '.....s',
    '....rsr',
    '....rqr',
  ],
  // Pickaxes.
  pickaxe: [
    '...BCCCCCB',
    '.BCDDDsDDDCB',
    'BC....s....CB',
    'B.....s.....B',
    '......s',
    '......s',
    '......s',
    '......r',
    '......r',
    '......q',
  ],
  // Harder hits: a hit that knocks more things off.
  hits: [
    'G.....H',
    '.G...HH...G',
    '..G.HwH..G',
    '...HwwwH',
    'HHHwwwwwHHH',
    '...HwwwH',
    '..G.HwH..KK',
    '.G...HH..KJ',
    '.........',
    '..SS..NN',
    '..SR..NM',
  ],
  // Chunk hits: a block breaking into chunks.
  chunks: [
    'CCCC..DDD',
    'CBBC.DCCB',
    'CBBB.CCBB',
    'BBB...BB',
    '',
    '..DDC.CDDD',
    '.DCCBBCCCB',
    '.CCBB.BCBB',
    '..BB...BB',
  ],
  // Jackhammers.
  jackhammer: [
    'BBBBBBBBBB',
    'B..CDDC..B',
    '...CDDC',
    '...CDDC',
    '...KKKK',
    '...KLKK',
    '...KKKK',
    '....BB',
    '....CB',
    '....CB',
    '..H.DB.H',
    '.H..D...H',
  ],
  // Mega hit: a big burst.
  mega: [
    '.G.........G',
    '..G..GGG..G',
    '....GHHHG',
    '...GHHkHHG',
    '..GHHHkHHHG',
    'GGHHHHkHHHHGG',
    '..GHHHkHHHG',
    '...GHHHHHG',
    '....GHkHG',
    '..G..GGG..G',
    '.G.........G',
  ],
  // Quick feet: a sneaker, running.
  boot: [
    '....KKKK',
    '....KwwK',
    '....KKwK',
    'B...KKKKK',
    '...KKwKwKK',
    'BB.KKKKKKKKK',
    '...wwwwwwwwww',
    'B..AAAAAAAAAA',
  ],
  // String lights: bulbs on a sagging wire.
  bulbs: [
    'A..........A',
    '.A........A',
    '..AA....AA',
    '..H.AAAA.O',
    '.HGH..K..ON',
    '.GFG.KJK.NM',
    '......K',
  ],
  // Paved road: a road with its middle line.
  road: [
    '....BBBBBB',
    '...BBBHBBBB',
    '...BBBHBBBB',
    '..BBBBBBBBBB',
    '..BBBBHBBBBB',
    '.BBBBBHBBBBBB',
    '.BBBBBBBBBBBB',
    'BBBBBBHBBBBBBB',
    'BBBBBBHBBBBBBB',
  ],
  // Bigger baskets.
  basket: [
    '...r....r',
    '..r......r',
    '.r........r',
    'ssssssssssss',
    'stststststst',
    '.rsrsrsrsrs',
    '.srsrsrsrsr',
    '..rsrsrsrs',
    '..qqqqqqqq',
  ],
  // Pile pickers: a grabber on a stick, holding a red thing.
  grabber: [
    '..........BC',
    '.........BC',
    '........BC',
    '.......BC',
    '......BC',
    '..B.BC',
    '..BCC',
    '.BKKB',
    '.BKLKB',
    '..KKJ',
  ],
  // Back racks: a wooden rack full of junk.
  rack: [
    'r........r',
    'rKKSSGGNNr',
    'rKJSRGFNMr',
    'rrrrrrrrrr',
    'rNNKKSSGGr',
    'rNMKJSRGFr',
    'rrrrrrrrrr',
    'r........r',
    'r........r',
  ],
  // Helmets: a hard hat.
  helmet: [
    '....GGGG',
    '..GHHHGGGG',
    '.GHHGGGGGGF',
    '.GHGGGGGGGF',
    '.GGGGGGGGGF',
    'FFFFFFFFFFFF',
  ],
  // Lamp helmets: the hard hat with a lamp, shining.
  lamp_helmet: [
    '...GGGG',
    '.GHHHGGGG',
    'GHHGGGGGGF',
    'GHGGGGGDwDF.H',
    'GGGGGGGDwDFHH',
    'FFFFFFFFFFHH.H',
  ],
  // Bounce back: a sticking plaster.
  plaster: [
    '......XXX',
    '.....XXXXX',
    '....XXVXVX',
    '...XXXXXX',
    '..XVXVXX',
    '.XXXXXX',
    'XVXVXX',
    'XXXXX',
    '.XXX',
  ],
  // Heavy hitters: a bear's paw.
  paw: [
    '...ss..ss',
    '..stts.stts',
    'ss.sss.sss.ss',
    'tts.......stt',
    'sss.......sss',
    '....sssss',
    '..sstttttss',
    '.sttttttttss',
    '.ssssssssss',
    '..ssss.sss',
  ],
  // Rumbling stomps: a big foot coming down on cracked ground.
  stomp: [
    '...rsssr',
    '...rsssr',
    '...rsssr',
    '..rsssssrr',
    '.rsssssssr',
    'rssssssssr',
    'rtsrtsrtsr',
    'H.........H',
    'rrrrrrrrrrrr',
    'sqssssqsssss',
    'qsqs.sqsqsss',
  ],
  // Word of mouth: a speech bubble.
  speech: [
    '.wwwwwwwwww',
    'wwwwwwwwwwww',
    'wwkwwkwwkwww',
    'wwwwwwwwwwww',
    '.wwwwwwwwww',
    '..ww',
    '.ww',
    'w',
  ],
  // Posters: a poster with a star.
  poster: [
    'B.........B',
    'XXXXXXXXXXX',
    'XKKKKKKKKKX',
    'XKXXXHXXXKX',
    'XKXXHHHXXKX',
    'XKXXXHXXXKX',
    'XKKKKKKKKKX',
    'XXXXXXXXXXX',
    'XAAAAXAAAXX',
    'XXXXXXXXXXX',
    'XAAAXAAAAAX',
    'XXXXXXXXXXX',
  ],
  // The fair: a Ferris wheel (drawn below).
  wheel: null,
  // Strong fist: a red boxing glove.
  fist: [
    '..KKKKKK',
    '.KLLLKKKK',
    'KLLKKKKKKJ',
    'KLKKKKKKKJ',
    'KKKKKKKKKJ',
    'KKKKKKKKJJ',
    '.KKKKKKJJ',
    '..JJJJJJ',
    '..wwwwww',
    '..DDDDDD',
  ],
  // Giant fist: the glove, bigger, with a sparkle.
  big_fist: [
    '.KKKKKKK...H',
    'KLLLLKKKK.HwH',
    'KLLKKKKKKJ.H',
    'KLKKKKKKKKJ',
    'KKKKKKKKKKJ',
    'KKKKKKKKKKJ',
    'KKKKKKKKKJJ',
    '.KKKKKKKJJ',
    '..JJJJJJJ',
    '..wwwwwww',
    '..DDDDDDD',
  ],
  // Quake fist: the glove punching cracked ground.
  quake_fist: [
    '...KKKKKK',
    '..KLLLKKKK',
    '..KLKKKKKJ',
    '..KKKKKKKJ',
    '...KKKKKJ',
    '....JJJJ',
    'H..........H',
    '.H........H',
    'rrrrrrrrrrrr',
    'ssqsssqsssqs',
    'sqsqsqsqsqss',
  ],
  // Quick hands: an open hand with speed lines.
  hand: [
    '....s.s.s',
    '...ststst',
    '...ststst.s',
    'B..ststststs',
    '...tttttttts',
    'BB.ttttttts',
    '...tttttts',
    'B...ttttts',
    '....sssss',
  ],
  // Shockwave: a ring (drawn below).
  ring: null,
  // Aftershock: two rings (drawn below).
  rings: null,
  // Deep breath: puffed-up lungs.
  lungs: [
    '.....ss',
    '.....ss',
    '..LL.ss.LL',
    '.LLKKssKKLL',
    '.LKKKssKKKL',
    'LKKKJssJKKKK',
    'LKKK.ss.KKKK',
    'KKKJ....JKKJ',
    'KKKJ....JKKJ',
    'KKJ......JKJ',
    '.J........J',
  ],
  // Second wind: a bottle of fizzy drink.
  bottle: [
    '....KKK',
    '....JJJ',
    '....SSS',
    '....SRS...H',
    '...SSSSS',
    '..SwSSSSR.H',
    '..SwSSSSR',
    '..wwwwwww',
    '..wHHHHHw',
    '..wwwwwww',
    '..SwSSSSR',
    '..SSSSSRR',
    '...RRRRR',
  ],
  // Iron arms: a dumbbell.
  dumbbell: [
    '.CC......CC',
    'CDDB....CDDB',
    'CDBB....CDBB',
    'CDBBCCCCCDBB',
    'CDBBBBBBCDBB',
    'CDBBAAAACDBB',
    'CDBB....CDBB',
    'CBBA....CBBA',
    '.AA......AA',
  ],
  // Sharp eyes: an eye.
  eye: [
    '...kkkkkk',
    '.kkwwwwwwkk',
    'kwwwNNNNwwwk',
    'kwwNMkkMNwwk',
    'kwwNMkwMNwwk',
    'kwwwNNNNwwwk',
    '.kkwwwwwwkk',
    '...kkkkkk',
  ],
  // Quick climbing: a ladder and an arrow up.
  climb: [
    'r...r...S',
    'rsssr..SSS',
    'r...r.SSSSS',
    'r...r...S',
    'rsssr...S',
    'r...r...S',
    'r...r...S',
    'rsssr',
    'r...r',
  ],
  // Fast winch: a winch drum with its rope and crank.
  winch: [
    '....r',
    '....r',
    '..BBBBBB',
    '.BCDDDDCB',
    '.BrsrsrsB.DD',
    '.BsrsrsrB.C',
    '.BCCCCCCBCC',
    '..BBBBBB',
    '..A....A',
    '.AAA..AAA',
  ],
  // Bigger platform: a pallet stacked with boxes.
  pallet: [
    '..ss..KK',
    '..st..KL',
    'GGssNNKKSS',
    'GHstNOKLSS',
    'GGssNNKKSS',
    'tttttttttt',
    'r.r..r..r.r',
    'tttttttttt',
  ],
  // Faster belts: a belt with speed arrows.
  fast_belt: [
    '...SS..SS',
    '....SS..SS',
    '...SS..SS',
    '',
    '.AAAAAAAAAAA',
    'BCDBCDBCDBCDB',
    'AAAAAAAAAAAAA',
    '.tt.......tt',
  ],
  // Longer belts: a long belt, arrows both ways.
  long_belt: [
    '.S........S',
    'SS........SS',
    'SSSSSSSSSSSS',
    'SS........SS',
    '.S........S',
    '',
    'AAAAAAAAAAAA',
    'BCDBCDBCDBCD',
    'AAAAAAAAAAAA',
  ],
  // Wider belts: a belt seen from above, two lanes of junk side by side.
  wide_belt: [
    'AAAAAAAAAAAA',
    'BKKBBGGBBKKB',
    'BKKBBGGBBKKB',
    'CCCCCCCCCCCC',
    'BBGGBBKKBBGG',
    'BBGGBBKKBBGG',
    'AAAAAAAAAAAA',
    '.tt......tt',
  ],
  // Packing drill: a pressed bundle of junk with two straps round it.
  bundle: [
    'KLKGtGDCtCDD',
    'KKKGtFCCtBDC',
    'JKKFtFCBtBCC',
    'tttttttttttt',
    'NNCCtKKLtGGG',
    'MNCBtKKKtFGG',
    'MMBBtJKKtFFG',
    'ssssssssssss',
    'CDSStNNDtCKK',
    'CCSRtMNDtCJK',
    'BCRRtMMCtBJJ',
  ],
  // Power naps: a fat pillow, and somebody snoring into it.
  pillow: [
    '.......OOOO',
    '..OOO....O',
    '...O....O',
    '..OOO..OOOO',
    '',
    'D.........D',
    'wwwwwwwwwww',
    '.wwDwwwwwww',
    '.wwwDDwwwDw',
    '.wwwwwwDDww',
    'wDwwwwwwwDD',
    'DDDDDDDDDDC',
    'C.........C',
  ],
  // Diamond polisher: a cut diamond that sparkles.
  gem: [
    '...........w',
    '..........www',
    '..8777777..w',
    '.877877776',
    '87777877766',
    '76767676665',
    '.767767665',
    '..7677665',
    '...76665',
    'w...765',
    '.....6',
  ],
};

const DRAWN = {
  wheel(cv) {
    ring(cv, 4.5, 5.5, P.metal[2]);
    for (let a = 0; a < 4; a++) {
      const ang = a * Math.PI / 4;
      for (let t = -4; t <= 4; t++) cv.set(Math.round(7.5 + Math.cos(ang) * t), Math.round(6.5 + Math.sin(ang) * t), P.metal[1]);
    }
    cv.set(7, 6, P.yellow[3]); cv.set(8, 6, P.yellow[3]);
    [[7, 0, P.red[2]], [13, 6, P.blue[1]], [7, 12, P.green[3]], [1, 6, P.yellow[2]]].forEach(([x, y, c]) => { cv.set(x, y, c); cv.set(x + 1, y, c); });
    for (let y = 8; y <= 14; y++) { cv.set(7 - Math.floor((y - 7) / 2), y, P.wood[2]); cv.set(8 + Math.floor((y - 7) / 2), y, P.wood[2]); }
    // Raise everything one row so the outline fits round the legs.
    const up = new Canvas(TREE_ICON, TREE_ICON);
    up.paste(cv, 0, 1);
    cv.px = up.px;
  },
  ring(cv) {
    ring(cv, 5, 6.5, P.teal[2]);
    ring(cv, 3.5, 5, P.teal[1], (x, y) => (x + y) % 2 === 0);
    ring(cv, 0, 1.5, P.eyeW);
  },
  rings(cv) {
    ring(cv, 5.5, 6.8, P.teal[2]);
    ring(cv, 2.8, 4, P.teal[1]);
    ring(cv, 0, 1.2, P.eyeW);
  },
};

const TREE_ICON_NAMES = Object.keys(ICONS);

function icon(name) {
  const cv = new Canvas(TREE_ICON, TREE_ICON);
  if (DRAWN[name]) DRAWN[name](cv);
  else {
    const rows = ICONS[name];
    const w = Math.max(...rows.map((r) => r.length));
    if (w > TREE_ICON - 2 || rows.length > TREE_ICON - 2) throw new Error(`tree icon ${name} is bigger than 14 x 14`);
    const padded = rows.map((r) => r.padEnd(w, '.'));
    sprite(cv, padded, Math.floor((TREE_ICON - w) / 2), Math.floor((TREE_ICON - rows.length) / 2));
  }
  outline(cv);
  return cv;
}

function treeIconsSheet() {
  const cv = new Canvas(TREE_ICON * TREE_ICON_NAMES.length, TREE_ICON * 2);
  TREE_ICON_NAMES.forEach((name, i) => {
    const one = icon(name);
    cv.paste(one, i * TREE_ICON, 0);
    cv.paste(silhouette(one), i * TREE_ICON, TREE_ICON);
  });
  return blowUp(cv, UI_SCALE);
}

// ---------------------------------------------------------------- milestone pictures
// MILESTONE square, cut to a circle of MILESTONE_RADIUS (it sits inside the big node's ring).
const MILESTONE = 50;
const MILESTONE_RADIUS = 24;

// A cell of a sheet canvas.
function cellOf(sheet, [w, h], col, row) {
  const cv = new Canvas(w, h);
  for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) cv.set(x, y, sheet.get(col * w + x, row * h + y));
  return cv;
}

// Rock behind a scene in the pit: dark, dithered.
function rock(cv) {
  for (let y = 0; y < cv.h; y++) for (let x = 0; x < cv.w; x++) cv.set(x, y, (x * 3 + y * 5) % 11 === 0 ? P.wood[1] : P.wood[0]);
}

function tile(cv, t, x0, y0, nx, ny) {
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) cv.paste(t, x0 + i * t.w, y0 + j * t.h);
}

// A few junk bits lying on a walkway or a belt.
function junk(cv, x0, y, every = 6) {
  const colours = [[P.red[2], P.red[1]], [P.yellow[2], P.yellow[1]], [P.blue[1], P.blue[0]], [P.green[3], P.green[2]]];
  for (let i = 0, x = x0; x < cv.w - 4; i++, x += every) {
    const [a, b] = colours[i % colours.length];
    for (const [dx, dy, c] of [[0, -3, a], [1, -3, a], [2, -3, b], [0, -2, b], [1, -2, a], [2, -2, b], [0, -1, b], [1, -1, b], [2, -1, b]]) cv.set(x + dx, y + dy, c);
  }
}

const PICTURES = {
  // The garage opens bears: a bear, waving hello from its idle pose.
  bear(cv) {
    const bear = cellOf(big.bear(), [72, 80], 0, 2);
    cv.paste(bear, 25 - 34, 49 - 77 + 12);
  },
  // The factory opens golems.
  golem(cv) {
    const golem = cellOf(big.golem(), [80, 100], 0, 2);
    cv.paste(golem, 25 - 40, 49 - 97 + 24);
  },
  // Drills: a smasher with a drill.
  drill(cv) {
    const r = raccoonCell('smasher_drill', 'work', 1);
    cv.paste(r, 25 - 16 - 8, 38 - 29);
    for (let x = 0; x < MILESTONE; x++) { cv.set(x, 39, P.wood[1]); cv.set(x, 40, P.wood[0]); }
    for (const [x, y] of [[36, 30], [38, 26], [41, 33]]) sprite(cv, ['.H.', 'HwH', '.H.'], x, y);
  },
  // A new level of the pit: its walkway, a post under it, a ladder down and junk at the face.
  level(cv) {
    rock(cv);
    const planks = pit.planks(), ladder = pit.ladder(), post = pit.post();
    tile(cv, ladder, 8, 0, 1, 5);
    tile(cv, planks, 0, 30, 5, 1);
    tile(cv, post, 20, 34, 1, 2);
    tile(cv, post, 40, 34, 1, 2);
    junk(cv, 22, 30, 5);
    for (let y = 0; y < 30; y++) for (let x = 40; x < MILESTONE; x++) if (x - 40 > (30 - y) / 3) cv.set(x, y, (x + y) % 3 ? P.metal[1] : P.metal[0]);
  },
  // More ladders: two ladders side by side, down to a walkway.
  ladders(cv) {
    rock(cv);
    const planks = pit.planks(), ladder = pit.ladder();
    tile(cv, planks, 0, 36, 5, 1);
    tile(cv, ladder, 14, 0, 1, 4);
    tile(cv, ladder, 28, 0, 1, 4);
    sprite(cv, ['..S..', '.SSS.', 'SSSSS', '..S..', '..S..'], 40, 8);
  },
  // The lift: the platform on its ropes in the well, loaded.
  lift(cv) {
    rock(cv);
    for (let y = 0; y < MILESTONE; y++) for (let x = 5; x < 45; x++) cv.set(x, y, P.k);
    const lift = cellOf(pit.lift(), [40, 30], 0, 0);
    for (let y = 0; y < 14; y++) { cv.set(24, y, P.metal[2]); cv.set(25, y, P.metal[1]); }
    cv.paste(lift, 5, 14);
    junk(cv, 12, 14 + 26, 6);
  },
  // The conveyor belt, carrying junk along.
  belt(cv) {
    const band = pit.belt(), frame = pit.beltframe(), drum = cellOf(pit.beltdrum(), [8, 8], 0, 0);
    tile(cv, band, 4, 24, 5, 1);
    tile(cv, frame, 4, 28, 5, 1);
    cv.paste(drum, 0, 24);
    cv.paste(drum, 42, 24);
    junk(cv, 8, 24, 7);
    for (let y = 32; y < 42; y++) { cv.set(10, y, P.wood[1]); cv.set(38, y, P.wood[1]); }
  },
  // Belts along the levels: a belt on a level's walkway, in the pit.
  level_belts(cv) {
    rock(cv);
    const planks = pit.planks(), band = pit.belt(), frame = pit.beltframe(), drum = cellOf(pit.beltdrum(), [8, 8], 0, 0);
    tile(cv, planks, 0, 34, 5, 1);
    tile(cv, band, 6, 26, 5, 1);
    tile(cv, frame, 6, 30, 5, 1);
    cv.paste(drum, 2, 26);
    junk(cv, 12, 26, 7);
    sprite(cv, ['..S..', '..SS.', 'SSSSS', '..SS.', '..S..'], 40, 14);
  },
  // The hand-cranked belt: a short belt with the crank on its start drum, junk riding along.
  crank_belt(cv) {
    const band = pit.belt(), frame = pit.beltframe(), drum = cellOf(pit.beltdrum(), [8, 8], 0, 0);
    const crank = cellOf(pit.beltcrank(), [12, 12], 1, 0);
    tile(cv, band, 4, 26, 5, 1);
    tile(cv, frame, 4, 30, 5, 1);
    cv.paste(drum, 0, 26);
    cv.paste(drum, 40, 26);
    cv.paste(crank, 38, 24);
    junk(cv, 8, 26, 7);
    for (let y = 34; y < 44; y++) { cv.set(10, y, P.wood[1]); cv.set(36, y, P.wood[1]); }
  },
  // The junk pipe: a glass tube up out of the pit, junk shooting up inside it.
  pipe(cv) {
    rock(cv);
    const up = pit.pipe(), side = pit.pipeside();
    tile(cv, up, 30, 14, 1, 5);
    tile(cv, side, 6, 6, 4, 1);
    tile(cv, up, 30, 6, 1, 1);
    sprite(cv, ['TT', 'TU'], 33, 30);
    sprite(cv, ['II', 'IJ'], 34, 20);
    sprite(cv, ['GG', 'GH'], 18, 9);
    sprite(cv, ['..S..', '.SSS.', 'SSSSS', '..S..', '..S..'], 12, 30);
  },
};

const MILESTONE_NAMES = Object.keys(PICTURES);

function picture(name) {
  const cv = new Canvas(MILESTONE, MILESTONE);
  PICTURES[name](cv);
  // Cut round, with a dark edge.
  const m = MILESTONE / 2;
  for (let y = 0; y < MILESTONE; y++) for (let x = 0; x < MILESTONE; x++) {
    const d = Math.hypot(x + 0.5 - m, y + 0.5 - m);
    if (d >= MILESTONE_RADIUS + 1) cv.px[y * MILESTONE + x] = null;
    else if (d >= MILESTONE_RADIUS && cv.get(x, y)) cv.set(x, y, P.k);
  }
  return cv;
}

function milestonesSheet() {
  const cv = new Canvas(MILESTONE * MILESTONE_NAMES.length, MILESTONE * 2);
  MILESTONE_NAMES.forEach((name, i) => {
    const one = picture(name);
    cv.paste(one, i * MILESTONE, 0);
    cv.paste(silhouette(one), i * MILESTONE, MILESTONE);
  });
  return blowUp(cv, UI_SCALE);
}

// ---------------------------------------------------------------- the big node
// BIG_NODE square, centred: 0 bought (a disc), 1 open (a ring round a dark middle), 2 still far (a
// dithered ring), 3, 4 can be bought (a ring that breathes), 5 under the mouse (a white ring), and 6
// the gold frame round them all, which keeps its colours.
const BIG_NODE = 72;
const BIG_RADIUS = 26;
const FRAME_WIDTH = 3;
const BIG_PICTURES = 7;

function ringAt(cv, x0, y0, from, to, c, test = () => true) {
  const m = BIG_NODE / 2;
  for (let y = 0; y < BIG_NODE; y++) for (let x = 0; x < BIG_NODE; x++) {
    const d = Math.hypot(x + 0.5 - m, y + 0.5 - m);
    if (d >= from && d < to && test(x, y)) cv.set(x0 + x, y0 + y, c);
  }
}

function bigNodePicture(cv, x0, y0, i) {
  const r = BIG_RADIUS, out = r + FRAME_WIDTH;
  if (i === 0) { ringAt(cv, x0, y0, 0, r, P.eyeW); return; }
  if (i === 1 || i === 2) {
    ringAt(cv, x0, y0, 0, r - 2, '#262b44');
    ringAt(cv, x0, y0, r - 2, r, P.eyeW, i === 2 ? (x, y) => (x + y) % 2 === 0 : undefined);
    return;
  }
  if (i === 6) {
    // Lit from the top left, shaded bottom right, a dark line inside and out.
    const m = BIG_NODE / 2;
    ringAt(cv, x0, y0, r - 1, out + 1, P.k);
    ringAt(cv, x0, y0, r, out, P.yellow[2]);
    for (let y = 0; y < BIG_NODE; y++) for (let x = 0; x < BIG_NODE; x++) {
      if (cv.get(x0 + x, y0 + y) !== P.yellow[2]) continue;
      const side = (x + 0.5 - m) + (y + 0.5 - m);
      if (side < -r * 0.7) cv.set(x0 + x, y0 + y, P.yellow[3]);
      else if (side > r * 0.7) cv.set(x0 + x, y0 + y, P.yellow[1]);
    }
    // Four rivets, in the middle of the band at the top, bottom, left and right.
    const near = m - r - 2, far = m + r + 1;
    for (const [rx, ry] of [[m - 1, near], [m, near], [m - 1, far], [m, far], [near, m - 1], [near, m], [far, m - 1], [far, m]]) {
      cv.set(x0 + rx, y0 + ry, P.eyeW);
    }
    return;
  }
  const at = i === 3 ? out + 2 : i === 4 ? out + 3 : out + 2;
  ringAt(cv, x0, y0, at - 1, at + 2, P.k);
  ringAt(cv, x0, y0, at, at + 1, P.eyeW);
}

function bigNodesSheet() {
  const cv = new Canvas(BIG_NODE * BIG_PICTURES, BIG_NODE);
  for (let i = 0; i < BIG_PICTURES; i++) bigNodePicture(cv, i * BIG_NODE, 0, i);
  return blowUp(cv, UI_SCALE);
}

module.exports = {
  sheets: { tree_icons: treeIconsSheet, milestones: milestonesSheet, big_nodes: bigNodesSheet },
  TREE_ICON, TREE_ICON_NAMES, MILESTONE, MILESTONE_NAMES, BIG_NODE, BIG_RADIUS, FRAME_WIDTH, BIG_PICTURES,
  icon, picture,
};
