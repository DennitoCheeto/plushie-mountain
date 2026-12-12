// Draws every pixel-art sprite sheet of the game (spec 05, §10) pixel by pixel and writes them as PNGs
// into src/art/. Every pixel is one of the 32 colours of Endesga 32; effects are dithered, never blended.
//
//   node tools/art/draw.js            draws every sheet
//   node tools/art/draw.js raccoons   draws only the sheets whose name starts with "raccoons"
//
// A sheet touched up by hand in Pixelorama is listed in tools/art/hand-edited.txt; this tool then
// leaves it alone. Sheet layouts (cell sizes, rows, columns) are mirrored in src/art/pixel_art.gd.
'use strict';
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..', '..');
const OUT = path.join(ROOT, 'src', 'art');
const HAND_EDITED = path.join(__dirname, 'hand-edited.txt');

const { png } = require('./pixels');

// ---------------------------------------------------------------- every sheet
const SHEETS = {
  ...require('./crew').sheets, ...require('./foreman').sheets, ...require('./big').sheets, ...require('./vehicles').sheets, ...require('./base').sheets,
  ...require('./things').sheets,
  ...require('./scenery').sheets, ...require('./ui').sheets, ...require('./pit').sheets, ...require('./tree').sheets,
};

const handEdited = fs.existsSync(HAND_EDITED)
  ? fs.readFileSync(HAND_EDITED, 'utf8').split('\n').map((l) => l.trim()).filter((l) => l && !l.startsWith('#'))
  : [];
for (const [name, draw] of Object.entries(SHEETS)) {
  if (process.argv[2] && !name.startsWith(process.argv[2])) continue;
  if (handEdited.includes(name)) { console.log(`${name}: hand-edited, left alone`); continue; }
  const cv = draw();
  png(path.join(OUT, `${name}.png`), cv);
  console.log(`${name}: ${cv.w}x${cv.h}`);
}
