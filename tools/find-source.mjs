// Finds a better-quality source for a voice clip and cuts the same line from it.
// Searches YouTube (yt-dlp), downloads the best audio of each result, and finds where the old clip sits in it by
// normalised cross-correlation on the speech band (300-3400 Hz at 8 kHz), which both copies share. The best match is
// cut from the full-quality source, with a short margin, to <out>/fff<id>.wav, and its score and bandwidth printed.
// The clip is also tried at PAL speed (25/23.976 faster or slower), as TV and DVD rips often run.
// A score near 1 is the same recording; below about 0.5 it is usually another take or no match. Listen before using.
// Needs ffmpeg and yt-dlp on PATH. Run from the addon folder:
//   node tools/find-source.mjs <id> "<search words>" <out dir> [results=5]
//   node tools/find-source.mjs <id> <url-or-file> <out dir>
import { execFile } from "node:child_process";
import { existsSync, mkdirSync, readdirSync } from "node:fs";
import { join } from "node:path";
import { promisify } from "node:util";

const run = promisify(execFile);
const RATE = 8000;
const BAND = "highpass=f=300:poles=2,lowpass=f=3400:poles=2";
const MARGIN = 0.08;            // seconds kept before and after the matched line
const MAX_SOURCE = 900;         // seconds; longer search results are skipped
const SPEEDS = [1, 25 / 23.976, 23.976 / 25];

// speed > 1 plays the file faster (and higher), as a PAL rip of a film does.
async function decode(file, speed = 1) {
    const filter = speed === 1 ? BAND : `asetrate=${Math.round(RATE * speed)},aresample=${RATE},${BAND}`;
    const { stdout } = await run("ffmpeg", ["-v", "error", "-i", file, "-af", filter, "-ac", "1", "-ar", String(RATE),
        "-f", "f32le", "-"], { encoding: "buffer", maxBuffer: 1 << 30 });
    return new Float32Array(stdout.buffer, stdout.byteOffset, stdout.length / 4);
}

// In-place iterative radix-2 FFT on separate real and imaginary arrays.
function fft(re, im, inverse) {
    const n = re.length;
    for (let i = 1, j = 0; i < n; i++) {
        let bit = n >> 1;
        for (; j & bit; bit >>= 1) j ^= bit;
        j ^= bit;
        if (i < j) {
            [re[i], re[j]] = [re[j], re[i]];
            [im[i], im[j]] = [im[j], im[i]];
        }
    }
    for (let len = 2; len <= n; len <<= 1) {
        const angle = (inverse ? 2 : -2) * Math.PI / len;
        const wr = Math.cos(angle), wi = Math.sin(angle);
        for (let i = 0; i < n; i += len) {
            let cr = 1, ci = 0;
            for (let k = 0; k < len / 2; k++) {
                const a = i + k, b = a + len / 2;
                const tr = re[b] * cr - im[b] * ci, ti = re[b] * ci + im[b] * cr;
                re[b] = re[a] - tr; im[b] = im[a] - ti;
                re[a] += tr; im[a] += ti;
                [cr, ci] = [cr * wr - ci * wi, cr * wi + ci * wr];
            }
        }
    }
}

// Best offset (seconds) of clip inside source, and its normalised correlation.
function locate(clip, source) {
    if (source.length < clip.length) return { offset: 0, score: 0 };
    let size = 1;
    while (size < source.length + clip.length) size <<= 1;
    const sr = new Float64Array(size), si = new Float64Array(size);
    const cr = new Float64Array(size), ci = new Float64Array(size);
    sr.set(source);
    for (let i = 0; i < clip.length; i++) cr[i] = clip[clip.length - 1 - i];
    fft(sr, si, false);
    fft(cr, ci, false);
    for (let i = 0; i < size; i++) {
        const r = sr[i] * cr[i] - si[i] * ci[i];
        si[i] = sr[i] * ci[i] + si[i] * cr[i];
        sr[i] = r;
    }
    fft(sr, si, true);
    let clipEnergy = 0;
    for (const v of clip) clipEnergy += v * v;
    const prefix = new Float64Array(source.length + 1);
    for (let i = 0; i < source.length; i++) prefix[i + 1] = prefix[i] + source[i] * source[i];
    let best = { offset: 0, score: 0 };
    for (let start = 0; start + clip.length <= source.length; start++) {
        const window = prefix[start + clip.length] - prefix[start];
        if (window <= 1e-9) continue;
        const score = sr[start + clip.length - 1] / size / Math.sqrt(clipEnergy * window);
        if (score > best.score) best = { offset: start / RATE, score };
    }
    return best;
}

// Highest band (kHz) whose energy is within 30 dB of the whole cut.
async function bandwidth(file) {
    const level = async (filter) => {
        const { stderr } = await run("ffmpeg", ["-hide_banner", "-nostats", "-i", file, "-af",
            filter ? `${filter},volumedetect` : "volumedetect", "-f", "null", "-"]);
        return Number(stderr.match(/mean_volume: (\S+)/)[1]);
    };
    const whole = await level("");
    let top = 0;
    for (const khz of [3.5, 7, 10, 15]) {
        if (await level(`highpass=f=${khz * 1000}:poles=2,highpass=f=${khz * 1000}:poles=2`) - whole > -30) top = khz;
    }
    return top;
}

async function sources(query, dir, count) {
    const target = /^https?:|^ytsearch/.test(query) ? query : `ytsearch${count}:${query}`;
    if (existsSync(query)) return [query];
    // IPv4 only: over IPv6 the connection to YouTube hangs instead of failing over.
    await run("yt-dlp", ["-q", "--no-warnings", "--force-ipv4", "--no-playlist", "-f", "bestaudio", "--match-filter",
        `duration<${MAX_SOURCE}`, "-o", join(dir, "%(id)s.%(ext)s"), target], { maxBuffer: 1 << 24 })
        .catch((error) => console.error(`yt-dlp: ${error.message.split("\n").slice(-2).join(" ")}`));
    return readdirSync(dir).filter((name) => !name.endsWith(".part")).map((name) => join(dir, name));
}

const [id, query, out, count = "5"] = process.argv.slice(2);
if (!id || !query || !out) {
    console.error('usage: node tools/find-source.mjs <id> "<search words>|<url>|<file>" <out dir> [results]');
    process.exit(1);
}
const code = `fff${String(id).padStart(3, "0")}`;
const downloads = join(out, "src", code);
mkdirSync(downloads, { recursive: true });
// A clip that ran at speed is found in the source slowed to 1/speed.
const clips = await Promise.all(SPEEDS.map((speed) => decode(join("sounds", `${code}.mp3`), 1 / speed)));
let best = { score: 0 };
for (const file of await sources(query, downloads, count)) {
    const source = await decode(file);
    for (const [i, clip] of clips.entries()) {
        const match = locate(clip, source);
        console.log(`${file}: score ${match.score.toFixed(2)} at ${match.offset.toFixed(2)} s, speed ${SPEEDS[i].toFixed(3)}`);
        if (match.score > best.score) best = { ...match, file, speed: SPEEDS[i], duration: clip.length / RATE };
    }
}
if (!best.file) {
    console.log(`${code}: no source`);
    process.exit(1);
}
const cut = join(out, `${code}.wav`);
const start = Math.max(0, best.offset - MARGIN);
await run("ffmpeg", ["-v", "error", "-y", "-ss", start.toFixed(3), "-t", (best.duration + 2 * MARGIN).toFixed(3), "-i", best.file,
    "-ac", "1", cut]);
console.log(`${code}: best ${best.score.toFixed(2)} at speed ${best.speed.toFixed(3)} from ${best.file}, bandwidth ${await bandwidth(cut)} kHz -> ${cut}`);
