// Generates reshade/ascii_atlas.png: one white-on-black row of 5x7 pixel-font
// glyphs used by ShaderLab.fx. No dependencies: a tiny PNG encoder on zlib.
//
// Run with:  bun tools/make-ascii-atlas.js

import { deflateSync } from 'node:zlib';
import { mkdirSync, writeFileSync } from 'node:fs';

// Sized so the 5x7 font lands on whole pixels at the shader's default
// 12px cell height (each glyph dot = 2 atlas texels = 1 screen pixel).
const CELL_W = 16;
const CELL_H = 24;
const DOT = 2;
const OUT = 'reshade/ascii_atlas.png';

// Ramp order used by the shader: " .:-=+*#%@"
const GLYPHS = [
  [
    '.....',
    '.....',
    '.....',
    '.....',
    '.....',
    '.....',
    '.....',
  ],
  [
    '.....',
    '.....',
    '.....',
    '.....',
    '.....',
    '..X..',
    '..X..',
  ],
  [
    '.....',
    '..X..',
    '..X..',
    '.....',
    '..X..',
    '..X..',
    '.....',
  ],
  [
    '.....',
    '.....',
    '.....',
    '.XXX.',
    '.....',
    '.....',
    '.....',
  ],
  [
    '.....',
    '.....',
    '.XXX.',
    '.....',
    '.XXX.',
    '.....',
    '.....',
  ],
  [
    '.....',
    '..X..',
    '..X..',
    '.XXX.',
    '..X..',
    '..X..',
    '.....',
  ],
  [
    '.....',
    '..X..',
    'X.X.X',
    '.XXX.',
    'X.X.X',
    '..X..',
    '.....',
  ],
  [
    '.X.X.',
    '.X.X.',
    'XXXXX',
    '.X.X.',
    'XXXXX',
    '.X.X.',
    '.X.X.',
  ],
  [
    'XX..X',
    'XX.X.',
    '...X.',
    '..X..',
    '.X...',
    'X..XX',
    '...XX',
  ],
  [
    '.XXX.',
    'X...X',
    'X.XXX',
    'X.X.X',
    'X.XXX',
    'X....',
    '.XXX.',
  ],
];

for (const [i, glyph] of GLYPHS.entries()) {
  if (glyph.length !== 7) throw new Error(`Glyph ${i} needs 7 rows`);
  for (const row of glyph) {
    if (row.length !== 5) throw new Error(`Glyph ${i} has a row of length ${row.length}`);
  }
}

const width = CELL_W * GLYPHS.length;
const height = CELL_H;
const pixels = Buffer.alloc(width * height * 4);

// Opaque black background.
for (let i = 3; i < pixels.length; i += 4) pixels[i] = 255;

const glyphW = 5 * DOT;
const glyphH = 7 * DOT;
const x0 = Math.floor((CELL_W - glyphW) / 2);
const y0 = Math.floor((CELL_H - glyphH) / 2);

GLYPHS.forEach((glyph, col) => {
  const originX = col * CELL_W + x0;
  const originY = y0;
  for (let gy = 0; gy < 7; gy += 1) {
    for (let gx = 0; gx < 5; gx += 1) {
      if (glyph[gy][gx] !== 'X') continue;
      for (let py = 0; py < DOT; py += 1) {
        for (let px = 0; px < DOT; px += 1) {
          const x = originX + gx * DOT + px;
          const y = originY + gy * DOT + py;
          const index = (y * width + x) * 4;
          pixels[index] = 255;
          pixels[index + 1] = 255;
          pixels[index + 2] = 255;
          pixels[index + 3] = 255;
        }
      }
    }
  }
});

// ---------------------------------------------------------------- PNG encoding

const CRC_TABLE = (() => {
  const table = new Uint32Array(256);
  for (let n = 0; n < 256; n += 1) {
    let c = n;
    for (let k = 0; k < 8; k += 1) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    table[n] = c >>> 0;
  }
  return table;
})();

function crc32(buffer) {
  let crc = 0xffffffff;
  for (const byte of buffer) crc = CRC_TABLE[(crc ^ byte) & 0xff] ^ (crc >>> 8);
  return (crc ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
  const length = Buffer.alloc(4);
  length.writeUInt32BE(data.length, 0);
  const body = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(body), 0);
  return Buffer.concat([length, body, crc]);
}

const ihdr = Buffer.alloc(13);
ihdr.writeUInt32BE(width, 0);
ihdr.writeUInt32BE(height, 4);
ihdr[8] = 8; // bit depth
ihdr[9] = 6; // colour type: RGBA
ihdr[10] = 0; // deflate
ihdr[11] = 0; // adaptive filtering
ihdr[12] = 0; // no interlace

const stride = width * 4 + 1;
const raw = Buffer.alloc(stride * height);
for (let y = 0; y < height; y += 1) {
  raw[y * stride] = 0; // filter: none
  pixels.copy(raw, y * stride + 1, y * width * 4, (y + 1) * width * 4);
}

const png = Buffer.concat([
  Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
  chunk('IHDR', ihdr),
  chunk('IDAT', deflateSync(raw, { level: 9 })),
  chunk('IEND', Buffer.alloc(0)),
]);

mkdirSync('reshade', { recursive: true });
writeFileSync(OUT, png);
console.log(`Wrote ${OUT} (${width}×${height}, ${png.length} bytes, ${GLYPHS.length} glyphs)`);
