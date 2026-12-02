// Draws the two textures the plates are built from, white so the addon tints them:
//   media/round.png  a filled rounded square
//   media/ring.png   the outline of the same square
// Both are drawn as nine-slice textures: the addon stretches the middle and keeps the corners (SLICE px).
// Run from the addon folder: node tools/rounded.mjs
import { writeFileSync } from "node:fs";
import { deflateSync } from "node:zlib";

const SIZE = 32;          // texture side, px
const RADIUS = 7;         // corner radius, px
const STROKE = 1.25;      // outline width, px
const SAMPLES = 8;        // subsamples per axis for smooth edges
// The addon slices both 9 px in from each edge (Style.lua, SLICE); keep RADIUS below that.

// Signed distance from (x, y) to the edge of the rounded square: negative inside.
function distance(x, y) {
    const half = SIZE / 2 - 0.5;
    const qx = Math.abs(x - SIZE / 2) - (half - RADIUS);
    const qy = Math.abs(y - SIZE / 2) - (half - RADIUS);
    const outside = Math.hypot(Math.max(qx, 0), Math.max(qy, 0));
    return outside + Math.min(Math.max(qx, qy), 0) - RADIUS;
}

function draw(inside) {
    const pixels = Buffer.alloc(SIZE * SIZE * 4);
    for (let y = 0; y < SIZE; y++) {
        for (let x = 0; x < SIZE; x++) {
            let hits = 0;
            for (let sy = 0; sy < SAMPLES; sy++) {
                for (let sx = 0; sx < SAMPLES; sx++) {
                    if (inside(distance(x + (sx + 0.5) / SAMPLES, y + (sy + 0.5) / SAMPLES))) hits++;
                }
            }
            const at = (y * SIZE + x) * 4;
            pixels.fill(255, at, at + 3);
            pixels[at + 3] = Math.round((255 * hits) / (SAMPLES * SAMPLES));
        }
    }
    return pixels;
}

const CRC_TABLE = Array.from({ length: 256 }, (_, n) => {
    let c = n;
    for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1;
    return c >>> 0;
});

function crc32(buffer) {
    let c = 0xffffffff;
    for (const byte of buffer) c = CRC_TABLE[(c ^ byte) & 0xff] ^ (c >>> 8);
    return (c ^ 0xffffffff) >>> 0;
}

function chunk(type, data) {
    const length = Buffer.alloc(4);
    length.writeUInt32BE(data.length);
    const body = Buffer.concat([Buffer.from(type, "ascii"), data]);
    const crc = Buffer.alloc(4);
    crc.writeUInt32BE(crc32(body));
    return Buffer.concat([length, body, crc]);
}

function png(pixels) {
    const header = Buffer.alloc(13);
    header.writeUInt32BE(SIZE, 0);
    header.writeUInt32BE(SIZE, 4);
    header.set([8, 6, 0, 0, 0], 8); // 8-bit RGBA
    const rows = [];
    for (let y = 0; y < SIZE; y++) {
        rows.push(Buffer.from([0]), pixels.subarray(y * SIZE * 4, (y + 1) * SIZE * 4));
    }
    return Buffer.concat([
        Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
        chunk("IHDR", header),
        chunk("IDAT", deflateSync(Buffer.concat(rows))),
        chunk("IEND", Buffer.alloc(0)),
    ]);
}

writeFileSync("media/round.png", png(draw((d) => d <= 0)));
writeFileSync("media/ring.png", png(draw((d) => d <= 0 && d > -STROKE)));
console.log("media/round.png, media/ring.png");
