import { sampleProject, prepareProject, resolveLayers } from './model.mjs';

// The engine's default Max Speed. Parts asked to go faster fall behind.
export const ENGINE_MAX_SPEED = 500;
const STEP = 1 / 120;
const TIMES = [0.13, 1.7, 3.9, 7.1, 11.3];

/** What this formation asks of real parts: speed, spacing, size and share. */
export function analyzeProject(input, { players = 1 } = {}) {
  const project = prepareProject(input), layers = resolveLayers(project);
  const { players: targeting, ...formation } = project;
  const sharing = targeting?.mode === 'each' ? Math.max(1, players) : 1;
  const parts = Math.max(1, Math.floor(project.parts / sharing));
  const stats = new Map(layers.map(layer => [layer.id, { id: layer.id, name: layer.name, parts: 0, fastest: 0 }]));
  const still = prepareProject({ ...formation, parts });
  const points = sampleProject(still);
  if (!points.length) return { layers: [], fastest: 0, spacing: 0, size: { x: 0, y: 0, z: 0 }, parts, warnings: [] };
  for (const point of points) stats.get(point.layerId).parts++;
  const probe = parts > 768 ? prepareProject({ ...formation, parts: 768 }) : still;
  for (const time of TIMES) {
    const before = sampleProject(probe, time), after = sampleProject(probe, time + STEP);
    before.forEach((a, i) => {
      const b = after[i], entry = stats.get(a.layerId);
      entry.fastest = Math.max(entry.fastest, Math.hypot(a.x - b.x, a.y - b.y, a.z - b.z) / STEP);
    });
  }
  const size = Object.fromEntries(['x', 'y', 'z'].map(axis => {
    let low = Infinity, high = -Infinity;
    for (const point of points) { low = Math.min(low, point[axis]); high = Math.max(high, point[axis]); }
    return [axis, high - low];
  }));
  const gaps = [], every = Math.max(1, Math.floor(points.length / 120));
  if (points.length > 1) for (let i = 0; i < points.length; i += every) {
    let nearest = Infinity;
    for (let j = 0; j < points.length; j++) if (i !== j) {
      const dx = points[i].x - points[j].x, dy = points[i].y - points[j].y, dz = points[i].z - points[j].z;
      nearest = Math.min(nearest, dx * dx + dy * dy + dz * dz);
    }
    gaps.push(Math.sqrt(nearest));
  }
  gaps.sort((a, b) => a - b);
  const spacing = gaps[Math.floor(gaps.length / 2)] || 0;
  const result = [...stats.values()], fastest = Math.max(...result.map(layer => layer.fastest));
  const warnings = [];
  for (const layer of result) {
    if (layer.fastest > ENGINE_MAX_SPEED) warnings.push({ layerId: layer.id, text: `${layer.name} moves at ${Math.round(layer.fastest).toLocaleString()} studs/s. Parts stop at Max Speed (${ENGINE_MAX_SPEED} by default) and will cut corners. Slow it down or make it smaller.` });
    if (layer.parts < 6 && result.length > 1) warnings.push({ layerId: layer.id, text: `${layer.name} only gets ${layer.parts} part${layer.parts === 1 ? '' : 's'}. Raise its part weight to keep it readable.` });
  }
  if (points.length > 24 && spacing < 1) warnings.push({ text: `Parts sit about ${spacing.toFixed(1)} studs apart, so they will push each other around. Make the shape bigger or spread parts over more layers.` });
  if (spacing > 22) warnings.push({ text: `Parts sit about ${Math.round(spacing)} studs apart, so the outline may be hard to read. Make it smaller or plan for more parts.` });
  if (sharing > 1 && parts < 24) warnings.push({ text: `With ${sharing} players, each copy gets ${parts} parts. Preview fewer players or use a simpler formation.` });
  return { layers: result, fastest, spacing, size, parts, warnings };
}
