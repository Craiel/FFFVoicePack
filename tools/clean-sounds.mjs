// Cleans voice clips in place so every line plays at the same loudness, starts at once and does not distort:
//   declip (only clips with a run of full-scale samples), trim silence at both ends (keeping a short tail),
//   gain to TARGET_LUFS, a peak limiter at CEILING for clips whose peaks would pass it, re-encode to 44.1 kHz mono MP3.
// Each run re-encodes, so run it once per clip: on new clips only, not on the whole folder again.
// Needs ffmpeg on PATH. Run from the addon folder:
//   node tools/clean-sounds.mjs sounds/fff558.mp3 sounds/fff559.mp3
import { execFile } from "node:child_process";
import { renameSync, rmSync } from "node:fs";
import { availableParallelism } from "node:os";
import { promisify } from "node:util";

const run = promisify(execFile);

const TARGET_LUFS = -16;
const CEILING = -2;         // dBFS sample peak after limiting; MP3 encoding adds up to about half a dB
const SILENCE = "-50dB";    // quieter than this at either end is trimmed
const KEEP = 0.05;          // seconds of that silence kept at each end
const CLIPPED_SAMPLES = 50; // more samples than this at 0 dBFS counts as clipped

const TRIM = [
    `silenceremove=start_periods=1:start_threshold=${SILENCE}:start_silence=${KEEP}`,
    "areverse",
    `silenceremove=start_periods=1:start_threshold=${SILENCE}:start_silence=${KEEP}`,
    "areverse",
].join(",");
const LIMIT = `alimiter=limit=${10 ** (CEILING / 20)}:level=false:latency=true`;

async function ffmpeg(args) {
    const { stderr } = await run("ffmpeg", ["-hide_banner", "-nostats", ...args], { maxBuffer: 1 << 24 });
    return stderr;
}

async function clipped(file) {
    const out = await ffmpeg(["-i", file, "-af", "volumedetect", "-f", "null", "-"]);
    const match = out.match(/histogram_0db: (\d+)/);
    return match !== null && Number(match[1]) > CLIPPED_SAMPLES;
}

// Integrated loudness (LUFS) and true peak (dBTP) of the clip after pre; ebur128 gives -70 LUFS under 400 ms.
async function measure(file, pre) {
    const out = await ffmpeg(["-i", file, "-af", `${pre},ebur128=peak=true`, "-f", "null", "-"]);
    const summary = out.slice(out.lastIndexOf("Summary:"));
    return {
        loudness: Number(summary.match(/I:\s+(\S+) LUFS/)[1]),
        peak: Number(summary.match(/Peak:\s+(\S+) dBFS/)[1]),
    };
}

async function clean(file) {
    const pre = `aresample=44100,${(await clipped(file)) ? "adeclip," : ""}${TRIM}`;
    const { loudness, peak } = await measure(file, pre);
    // A clip too short to have a loudness is raised to the ceiling instead.
    const short = loudness <= -70;
    const gain = short ? CEILING - peak : TARGET_LUFS - loudness;
    const temp = `${file}.tmp.mp3`;
    await ffmpeg(["-v", "error", "-y", "-i", file, "-af", `${pre},volume=${gain.toFixed(2)}dB,${LIMIT}`, "-ac", "1",
        "-map_metadata", "-1", "-c:a", "libmp3lame", "-q:a", "2", temp]);
    renameSync(temp, file);
    const level = short ? `short, peak ${peak} dBTP` : `${loudness} LUFS`;
    return `${file}: ${level}, gain ${gain.toFixed(1)} dB${pre.includes("adeclip") ? ", declipped" : ""}`;
}

const files = process.argv.slice(2);
if (files.length === 0) {
    console.error("usage: node tools/clean-sounds.mjs <clip.mp3>...");
    process.exit(1);
}
let failed = 0;
const queue = [...files];
await Promise.all(Array.from({ length: availableParallelism() }, async () => {
    for (let file = queue.shift(); file !== undefined; file = queue.shift()) {
        try {
            console.log(await clean(file));
        } catch (error) {
            failed++;
            rmSync(`${file}.tmp.mp3`, { force: true });
            console.error(`${file}: ${error.message.split("\n")[0]}`);
        }
    }
}));
process.exit(failed === 0 ? 0 : 1);
