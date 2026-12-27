import assert from 'node:assert/strict';
import { mkdtempSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';
import { createLayer, createProject, normalizeProject, prepareProject, sampleProject, formationExtent } from '../../builder/model.mjs';
import { PLAYER_MODES, previewCrowd, visitOrigin } from '../../builder/crowd.mjs';
import { exportLua } from '../../builder/exporter.mjs';

const project = players => ({
  version: 1, name: 'Players', parts: 61, layers: [
    createLayer('star', { id: 'a', spin: 40, position: { x: 5, y: 3, z: 0 } }),
    createLayer('vortex', { id: 'b', weight: 2 }),
    createLayer('ring', { id: 'c', flowSpeed: 7 }),
  ], controls: [], ...(players && { players }),
});
const distance = (a, b) => Math.hypot(a.x - b.x, a.y - b.y, a.z - b.z);

// Projects that do not use the feature are untouched, in JSON and in Lua.
assert.equal('players' in normalizeProject(project()), false);
assert.equal('players' in normalizeProject(project({ mode: 'core' })), false);
assert.equal(exportLua(project({ mode: 'core' })), exportLua(project()));
assert.doesNotMatch(exportLua(project()), /ServerWide|x6\.crowd/);
for (const bad of [[], 'each', { mode: 'nobody' }, { mode: 'visit', hold: 0 }, { mode: 'each', lift: NaN }, { mode: 'surround', padding: 501 }]) {
  assert.throws(() => normalizeProject(project(bad)), /Player targeting|must be between/);
}
const modes = Object.keys(PLAYER_MODES).filter(mode => mode !== 'core');
for (const mode of modes) {
  const value = normalizeProject(project({ mode, lift: 4 }));
  assert.deepEqual(normalizeProject(JSON.parse(JSON.stringify(value))), value, `${mode} survives saving`);
  assert.match(exportLua(value), /ServerWide = true/);
  // An empty server falls back to one formation at the core.
  const alone = sampleProject(value, 1.5), plain = sampleProject(project(), 1.5);
  if (mode !== 'surround') alone.forEach((point, i) => assert.ok(distance(point, { ...plain[i], y: plain[i].y + 4 }) < 1e-9));
  for (const count of [1, 3, 80]) {
    const points = sampleProject(value, 1.5, {}, previewCrowd(count, 1.5));
    assert.equal(points.length, 61);
    assert.ok(points.every(point => Number.isFinite(point.x + point.y + point.z)), `${mode} places every part with ${count} players`);
  }
}
{
  const crowd = previewCrowd(4, 0), points = sampleProject(project({ mode: 'each' }), 0, {}, crowd);
  const extent = formationExtent(project()) + 1e-6;
  points.forEach((point, i) => assert.ok(Math.hypot(point.x - crowd.members[i % 4].x, point.z - crowd.members[i % 4].z) <= extent));
  const around = sampleProject(project({ mode: 'surround', padding: 30 }), 0, {}, crowd);
  const reach = Math.max(...around.map(point => Math.hypot(point.x - crowd.center.x, point.z - crowd.center.z)));
  assert.ok(reach > crowd.radius, 'surround reaches past the farthest player');
  for (let t = 0; t < 12; t += 1 / 60) {
    assert.ok(distance(visitOrigin(crowd.members, crowd.path, t, 3), visitOrigin(crowd.members, crowd.path, t + 1 / 60, 3)) < 6, 'visits glide without jumps');
  }
}
{
  const input = createProject('orbit'), prepared = prepareProject(input);
  assert.equal(prepareProject(prepared), prepared, 'a prepared project is not validated again');
  assert.deepEqual(sampleProject(prepared, 2), sampleProject(input, 2));
}

const runtime = [process.env.LUAJIT, 'luajit', process.env.LUAU].filter(Boolean).find(name => !spawnSync(name, ['-v'], { encoding: 'utf8' }).error);
if (!runtime) console.log('Lua player parity skipped: set LUAJIT to enable it.');
else {
  const directory = mkdtempSync(join(tmpdir(), 'gravity-players-'));
  try {
    const vector = p => `Vector3.new(${p.x + 100},${p.y + 50},${p.z - 40})`;
    let script = `local V={} V.__index=V
Vector3={new=function(x,y,z) return setmetatable({X=x,Y=y,Z=z},V) end}
V.__add=function(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
V.__sub=function(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
V.__mul=function(a,s) return Vector3.new(a.X*s,a.Y*s,a.Z*s) end
local cen=Vector3.new(100,50,-40)
`;
    const expected = [];
    for (const mode of modes) for (const count of [0, 1, 5]) for (const time of [-3.3, 0, 2.9, 17.75]) {
      const value = project({ mode, lift: 6, hold: 2.5, padding: 15 }), crowd = count ? previewCrowd(count, time) : null;
      expected.push(...sampleProject(value, time, {}, crowd));
      script += `do local M=(function() ${exportLua(value)} end)()
local x6={pre={},n=61${crowd ? `,crowd={n=${count},${crowd.members.map(vector).join(',')},path={${crowd.path.map(i => i + 1).join(',')}},center=${vector(crowd.center)},radius=${crowd.radius}}` : ''}}
for i=1,61 do local _,t=M.f2({Position=cen},cen,{id=i},${time},{},{k10=1},x6,{c1=1}) print(string.format("%.9f %.9f %.9f",t.X-100,t.Y-50,t.Z+40)) end end
`;
    }
    const file = join(directory, 'players.lua');
    writeFileSync(file, script);
    const result = spawnSync(runtime, [file], { encoding: 'utf8', maxBuffer: 1 << 25 });
    assert.equal(result.status, 0, result.stderr);
    const actual = result.stdout.trim().split(/\r?\n/).map(line => line.split(' ').map(Number));
    assert.equal(actual.length, expected.length);
    actual.forEach(([x, y, z], i) => assert.ok(distance({ x, y, z }, expected[i]) < 1e-5, `Lua sample ${i}: ${[x, y, z]} vs ${JSON.stringify(expected[i])}`));
    console.log(`Lua player parity passed (${actual.length} targets).`);
  } finally { rmSync(directory, { recursive: true, force: true }); }
}
console.log('Builder players: modes, validation, empty-server fallback, glide continuity and prepared projects passed.');
