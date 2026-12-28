// Run after exporting. Exercise the same Worker players use when seeking,
// including the case where the assets binding omits Content-Length.
import assert from "node:assert/strict";
import { readdirSync, statSync } from "node:fs";
import { resolve } from "node:path";
import worker from "../src/index.ts";
import { MP4_SIZES } from "../src/media-sizes.ts";

const root = resolve(import.meta.dir, "../public");
const sources = await Promise.all(["app.js", "index.html"].map((name) => Bun.file(`${root}/${name}`).text()));
const refs = new Set(sources.join("\n").match(/media\/[\w./-]+\.(?:mp4|webp)/g));
for (const ref of refs) assert.ok(statSync(`${root}/${ref}`).size > 0, ref);

const movies = readdirSync(`${root}/media`, { recursive: true })
  .filter((name) => name.endsWith(".mp4"))
  .map((name) => `/media/${name}`)
  .sort();
assert.deepEqual(Object.keys(MP4_SIZES).sort(), movies, "Rebuild the site movie index");

let checked = 0;
for (const path of movies) {
  const file = Bun.file(root + path);
  const total = file.size;
  assert.equal(MP4_SIZES[path], total, path);
  assert.ok(total > 0 && total <= 25 * 1024 * 1024, path);
  for (const headers of [{ "Content-Length": String(total) }, {}]) {
    const ASSETS = {
      async fetch(req) {
        assert.equal(req.headers.get("Range"), null);
        return new Response(file.stream(), { headers });
      }
    };
    for (const [range, start, end] of [
      ["bytes=0-127", 0, 127],
      ["bytes=-73", total - 73, total - 1],
      [`bytes=${total - 128}-`, total - 128, total - 1]
    ]) {
      const req = new Request(`https://myaku.test${path}?v=3`, { headers: { Range: range } });
      const res = await worker.fetch(req, { ASSETS });
      assert.equal(res.status, 206, path);
      assert.equal(res.headers.get("Content-Range"), `bytes ${start}-${end}/${total}`, path);
      assert.equal(res.headers.get("Content-Length"), String(end - start + 1), path);
      assert.deepEqual(await res.bytes(), await file.slice(start, end + 1).bytes(), path);
      checked++;
    }
  }
}
console.log(`Verified ${refs.size} media references, ${movies.length} movies and ${checked} byte ranges.`);
