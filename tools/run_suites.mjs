// Run every offline suite in parallel: node tools/run_suites.mjs [name filter ...]
// Needs Lune on PATH. Browser suites (*_browser.cjs) need Playwright and are not included.
import { spawn } from "node:child_process";
import { readdirSync } from "node:fs";
import { availableParallelism } from "node:os";

const support = new Set(["robloxenv.lua", "robloxmath.lua", "runtime_fixture.lua",
  "web/builder_runtime.lua"]); // the last is driven by builder_runtime.test.mjs
const slow = ["disaster_shapes", "insane_shapes_smoke", "storm_mothership_motion", "shapes_smoke"];
const filters = process.argv.length > 2 ? process.argv.slice(2) : [""];
const rank = name => { const i = slow.findIndex(s => name.startsWith(s)); return i < 0 ? slow.length : i; };
const queue = [...readdirSync("tests"), ...readdirSync("tests/web").map(n => "web/" + n)]
  .filter(n => /\.lua$|\.test\.m?js$/.test(n) && !support.has(n) && filters.some(f => n.includes(f)))
  .sort((a, b) => rank(a) - rank(b));
if (!queue.length) { console.error("No suite matches " + filters.join(", ")); process.exit(1); }

const failed = [];
function run(name) {
  const started = Date.now();
  const [command, args] = name.endsWith(".lua")
    ? ["lune", ["run", "tools/test_luau.luau", "tests/" + name]] : [process.execPath, ["tests/" + name]];
  return new Promise(done => {
    let output = "", finished = false;
    const finish = code => {
      if (finished) return;
      finished = true;
      clearTimeout(timer);
      const last = output.trim().split(/\r?\n/).at(-1) ?? "";
      console.log(`${code === 0 ? "PASS" : "FAIL"} ${name} (${((Date.now() - started) / 1000).toFixed(1)}s) ${last.slice(0, 120)}`);
      if (code !== 0) failed.push({ name, output });
      done();
    };
    const child = spawn(command, args);
    const timer = setTimeout(() => { output += "\nTimed out after 10 minutes"; child.kill(); finish(1); }, 600000);
    child.stdout.on("data", d => output += d);
    child.stderr.on("data", d => output += d);
    child.on("error", error => { output += error; finish(1); });
    child.on("close", finish);
  });
}
const workers = Math.min(queue.length, Math.max(2, availableParallelism() - 1));
await Promise.all(Array.from({ length: workers }, async () => { while (queue.length) await run(queue.shift()); }));
for (const { name, output } of failed) console.log(`\n===== ${name}\n${output.trim().slice(-3000)}`);
console.log(failed.length ? `\n${failed.length} suite(s) failed` : "\nAll suites passed");
process.exit(failed.length ? 1 : 0);
