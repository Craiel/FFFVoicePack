// Finds a better-quality copy of a voice clip on myinstants.com and cuts the same line from it.
// Downloads the sounds a myinstants search lists (or one URL or file), and finds where the old clip sits in each by
// normalised cross-correlation on the speech band (300-3400 Hz at 8 kHz), which every copy shares. The clip is also
// tried at PAL speed (25/23.976 faster or slower), as TV and DVD rips often run.
// A score near 1 is the same recording; below MATCH it is another take or no match. Of the matches, the one with the
// widest bandwidth is cut, with a short margin, to <out>/fff<id>.wav. Listen before using it.
// Needs ffmpeg on PATH. Run from the addon folder:
//   node tools/find-source.mjs <id> "<search words>" <out dir> [results=8]
//   node tools/find-source.mjs <id> <url-or-file> <out dir>
import { execFile } from "node:child_process";
import { existsSync, mkdirSync, writeFileSync } from "node:fs";
import { basename, join } from "node:path";
import { promisify } from "node:util";

const run = promisify(execFile);
const RATE = 8000;
const BAND = "highpass=f=300:poles=2,lowpass=f=3400:poles=2";
const MARGIN = 0.08;            // seconds kept before and after the matched line
const MATCH = 0.5;              // lowest score taken as the same recording
const SPEEDS = [1, 25 / 23.976, 23.976 / 25];
const SITE = "https://www.myinstants.com";
const AGENT = { "User-Agent": "Mozilla/5.0" };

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
        // At 44.1 kHz a band above the file's own Nyquist is empty rather than folded back.
        const { stderr } = await run("ffmpeg", ["-hide_banner", "-nostats", "-i", file, "-af",
            `aresample=44100,${filter ? `${filter},` : ""}volumedetect`, "-f", "null", "-"]);
        return Number(stderr.match(/mean_volume: (\S+)/)[1]);
    };
    const whole = await level("");
    let top = 0;
    for (const khz of [3.5, 7, 10, 15]) {
        if (await level(`highpass=f=${khz * 1000}:poles=2,highpass=f=${khz * 1000}:poles=2`) - whole > -30) top = khz;
    }
    return top;
}

async function download(url, dir) {
    const file = join(dir, basename(new URL(url).pathname));
    if (!existsSync(file)) {
        const response = await fetch(url, { headers: AGENT });
        if (!response.ok) throw new Error(`${url}: HTTP ${response.status}`);
        writeFileSync(file, Buffer.from(await response.arrayBuffer()));
    }
    return file;
}

// The sound URLs of a myinstants search, in the site's order.
async function search(words, count) {
    const response = await fetch(`${SITE}/en/search/?name=${encodeURIComponent(words)}`, { headers: AGENT });
    if (response.status === 404) return [];     // the site answers a search with no results this way
    if (!response.ok) throw new Error(`search: HTTP ${response.status}`);
    const urls = [...(await response.text()).matchAll(/play\('(\/media\/sounds\/[^']+\.mp3)'/g)].map((m) => SITE + m[1]);
    return [...new Set(urls)].slice(0, count);
}

async function sources(query, dir, count) {
    if (existsSync(query)) return [query];
    const urls = /^https?:/.test(query) ? [query] : await search(query, count);
    const files = [];
    for (const url of urls) {
        try {
            files.push(await download(url, dir));
        } catch (error) {
            console.error(error.message);
        }
    }
    return files;
}

// Zeros on both sides let a source shorter than the clip, or one that cuts the line short, still be placed.
function padded(samples, room) {
    const out = new Float32Array(samples.length + 2 * room);
    out.set(samples, room);
    return out;
}

const [id, query, out, count = "8"] = process.argv.slice(2);
if (!id || !query || !out) {
    console.error('usage: node tools/find-source.mjs <id> "<search words>|<url>|<file>" <out dir> [results]');
    process.exit(1);
}
const code = `fff${String(id).padStart(3, "0")}`;
const downloads = join(out, "src", code);
mkdirSync(downloads, { recursive: true });
// A clip that ran at speed is found in the source slowed to 1/speed.
const clips = await Promise.all(SPEEDS.map((speed) => decode(join("sounds", `${code}.mp3`), 1 / speed)));
const room = Math.max(...clips.map((clip) => clip.length));
const matches = [];
for (const file of await sources(query, downloads, count)) {
    let best = { score: 0 };
    try {
        const source = padded(await decode(file), room);
        for (const [i, clip] of clips.entries()) {
            const match = locate(clip, source);
            if (match.score > best.score) {
                best = { ...match, offset: match.offset - room / RATE, file, speed: SPEEDS[i], duration: clip.length / RATE };
            }
        }
    } catch (error) {
        console.error(`${file}: ${error.message.split("\n")[0]}`);
        continue;
    }
    if (best.score >= MATCH) {
        best.cut = join(downloads, `${basename(file)}.cut.wav`);
        const start = Math.max(0, best.offset - MARGIN);
        await run("ffmpeg", ["-v", "error", "-y", "-ss", start.toFixed(3), "-t", (best.duration + 2 * MARGIN).toFixed(3),
            "-i", file, "-ac", "1", best.cut]);
        best.bandwidth = await bandwidth(best.cut);
        matches.push(best);
    }
    console.log(`  ${basename(file)}: score ${best.score.toFixed(2)} speed ${best.speed?.toFixed(3) ?? "-"}` +
        (best.cut ? `, bandwidth ${best.bandwidth} kHz` : ""));
}
const old = await bandwidth(join("sounds", `${code}.mp3`));
matches.sort((a, b) => b.bandwidth - a.bandwidth || b.score - a.score);
const pick = matches[0];
if (!pick || pick.bandwidth <= old) {
    console.log(`${code}: nothing better (now ${old} kHz${pick ? `, best match ${pick.bandwidth} kHz` : ", no match"})`);
    process.exit(1);
}
const cut = join(out, `${code}.wav`);
await run("cp", ["-f", pick.cut, cut]);
console.log(`${code}: ${old} -> ${pick.bandwidth} kHz, score ${pick.score.toFixed(2)} from ${basename(pick.file)} -> ${cut}`);
