// Draws media/pin.png: a white push pin leaning to the left, which the addon tints like its other glyphs.
// Run from the addon folder: node tools/pin.mjs [preview.png]
// With a second path it also writes the pin on a dark ground there, to look at.
import { writeFileSync } from "node:fs";
import { deflateSync } from "node:zlib";

const SIZE = 64;          // texture side, px
const SAMPLES = 8;        // subsamples per axis for smooth edges
const LEAN = 45;          // degrees the pin leans, head to the top right

// The upright pin, point down, centred on 0,0: [left, top, right, bottom, corner radius].
const PARTS = [
    [-10, -27, 10, -21, 2.5],   // cap
    [-6.5, -22, 6.5, -5, 0],    // body
    [-14, -6, 14, 1, 3],        // collar
];
const NEEDLE = { top: 0, bottom: 27, width: 3.2 };

function inRoundedRect(x, y, [left, top, right, bottom, radius]) {
    const cx = Math.min(Math.max(x, left + radius), right - radius);
    const cy = Math.min(Math.max(y, top + radius), bottom - radius);
    return x >= left && x <= right && y >= top && y <= bottom && Math.hypot(x - cx, y - cy) <= radius + 1e-9;
}

// The needle narrows to a point over its last third.
function inNeedle(x, y) {
    if (y < NEEDLE.top || y > NEEDLE.bottom) return false;
    const taperFrom = NEEDLE.bottom - (NEEDLE.bottom - NEEDLE.top) / 3;
    const half = NEEDLE.width / 2 * (y < taperFrom ? 1 : (NEEDLE.bottom - y) / (NEEDLE.bottom - taperFrom));
    return Math.abs(x) <= half;
}

function inPin(px, py) {
    // Turn the canvas point back into the upright pin's frame.
    const angle = (-LEAN * Math.PI) / 180;
    const dx = px - SIZE / 2, dy = py - SIZE / 2;
    const x = dx * Math.cos(angle) - dy * Math.sin(angle);
    const y = dx * Math.sin(angle) + dy * Math.cos(angle);
    return inNeedle(x, y) || PARTS.some((part) => inRoundedRect(x, y, part));
}

function draw(ground) {
    const pixels = Buffer.alloc(SIZE * SIZE * 4);
    for (let y = 0; y < SIZE; y++) {
        for (let x = 0; x < SIZE; x++) {
            let hits = 0;
            for (let sy = 0; sy < SAMPLES; sy++) {
                for (let sx = 0; sx < SAMPLES; sx++) {
                    if (inPin(x + (sx + 0.5) / SAMPLES, y + (sy + 0.5) / SAMPLES)) hits++;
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

writeFileSync("media/pin.png", png(draw()));
console.log("media/pin.png");
if (process.argv[2]) {
    writeFileSync(process.argv[2], png(draw(30)));
    console.log(process.argv[2]);
}
