// Draws media/stop.png: a white rounded square, the stop sign a playing line shows in place of its play arrow.
// The addon tints it like its other glyphs. Run from the addon folder: node tools/stop.mjs [preview.png]
// With a second path it also writes the square on a dark ground there, to look at.
import { writeFileSync } from "node:fs";
import { deflateSync } from "node:zlib";

const SIZE = 64;          // texture side, px
const SAMPLES = 8;        // subsamples per axis for smooth edges
// The square, a little smaller than the play arrow (media/play.png, 34 x 43 px) so both look the same weight.
const SQUARE = { left: 14, top: 13, right: 50, bottom: 49, radius: 5 };

function inSquare(x, y) {
    const { left, top, right, bottom, radius } = SQUARE;
    const cx = Math.min(Math.max(x, left + radius), right - radius);
    const cy = Math.min(Math.max(y, top + radius), bottom - radius);
    return x >= left && x <= right && y >= top && y <= bottom && Math.hypot(x - cx, y - cy) <= radius + 1e-9;
}

function draw(ground) {
    const pixels = Buffer.alloc(SIZE * SIZE * 4);
    for (let y = 0; y < SIZE; y++) {
        for (let x = 0; x < SIZE; x++) {
            let hits = 0;
            for (let sy = 0; sy < SAMPLES; sy++) {
                for (let sx = 0; sx < SAMPLES; sx++) {
                    if (inSquare(x + (sx + 0.5) / SAMPLES, y + (sy + 0.5) / SAMPLES)) hits++;
                }
            }
            const cover = hits / (SAMPLES * SAMPLES);
            const at = (y * SIZE + x) * 4;
            if (ground) {
                pixels.fill(Math.round(ground + (255 - ground) * cover), at, at + 3);
                pixels[at + 3] = 255;
            } else {
                pixels.fill(255, at, at + 3);
                pixels[at + 3] = Math.round(255 * cover);
            }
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

writeFileSync("media/stop.png", png(draw()));
console.log("media/stop.png");
if (process.argv[2]) {
    writeFileSync(process.argv[2], png(draw(30)));
    console.log(process.argv[2]);
}
