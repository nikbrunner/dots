// Encodes a folder of PNG frames as a looping animated WebP, merging identical consecutive frames.
// Usage: encode.mjs <frames-dir> <fps> <out.webp> [quality 0-100, lossless without it]
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";

const [dir, fps, out, quality] = process.argv.slice(2);
if (!dir || !(Number(fps) > 0) || !out) {
  console.error("Usage: encode.mjs <frames-dir> <fps> <out.webp> [quality]");
  process.exit(1);
}

const runs = [];
let total = 0;
let last;
for (const name of readdirSync(dir).sort()) {
  if (!name.endsWith(".png")) continue;
  const path = join(dir, name);
  const hash = createHash("md5").update(readFileSync(path)).digest("hex");
  if (hash !== last) runs.push({ path, start: total });
  last = hash;
  total++;
}
if (total === 0) {
  console.error(`No PNG frames in ${dir}.`);
  process.exit(1);
}

const ms = (frame) => Math.round((frame * 1000) / Number(fps));
const mode = quality === undefined ? ["-lossless"] : ["-lossy", "-q", quality];
const frames = runs.flatMap(({ path, start }, i) => [
  "-d",
  String(ms(runs[i + 1]?.start ?? total) - ms(start)),
  ...mode,
  path,
]);

// img2webp reads one frame at a time. `magick` holds all of them in memory, about 32 MB each at 2600x1450.
execFileSync("img2webp", ["-loop", "0", ...frames, "-o", out], {
  stdio: ["ignore", "ignore", "inherit"],
});
const kb = Math.round(statSync(out).size / 1024);
console.log(`${out}: ${total} frames, ${runs.length} distinct, ${ms(total) / 1000}s, ${kb} KB`);
