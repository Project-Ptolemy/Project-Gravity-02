// Where a formation goes when it targets other players. The exporter writes the
// same rules in Lua against the engine's live player list (x6.crowd).
export const PLAYER_MODES = Object.freeze({
  core: { label: 'Around your core', description: 'One formation at your Gravity core.' },
  each: { label: 'A copy on every player', description: 'Parts are shared out so each player gets the whole formation.' },
  layers: { label: 'One layer per player', description: 'Layers are dealt out in order: the first player gets layer 1, the next gets layer 2.' },
  visit: { label: 'Visit players in turn', description: 'The whole formation stops at one player, then glides to the next.' },
  surround: { label: 'Surround everyone', description: 'One formation, centered on the group and widened until everyone is inside.' },
});
export const PLAYER_FIELDS = Object.freeze({
  lift: { label: 'Height above target', unit: 'studs', min: -500, max: 500, step: 1, default: 0 },
  hold: { label: 'Time per player', unit: 's', min: 0.5, max: 60, step: 0.5, default: 4, modes: ['visit'] },
  padding: { label: 'Extra room', unit: 'studs', min: 0, max: 500, step: 1, default: 20, modes: ['surround'] },
});
const ORIGIN = Object.freeze({ x: 0, y: 0, z: 0 });
export const CORE_CROWD = Object.freeze({ members: [ORIGIN], path: [0], center: ORIGIN, radius: 0 });

/** Undefined means the ordinary core formation, so older projects are unchanged. */
export function normalizePlayers(input) {
  if (input === undefined || input === null) return undefined;
  if (typeof input !== 'object' || Array.isArray(input)) throw new Error('Player targeting must be an object.');
  if (!Object.hasOwn(PLAYER_MODES, input.mode)) throw new Error('Player targeting has an unsupported mode.');
  if (input.mode === 'core') return undefined;
  const players = { mode: input.mode };
  for (const [key, field] of Object.entries(PLAYER_FIELDS)) {
    const value = input[key] ?? field.default;
    if (typeof value !== 'number' || !Number.isFinite(value) || value < field.min || value > field.max) {
      throw new Error(`${field.label} must be between ${field.min} and ${field.max}.`);
    }
    players[key] = value;
  }
  return players;
}

/** Hold for 60% of each stop, then ease to the next player around the ring. */
export function visitOrigin(members, path, time, hold) {
  const beat = time / hold, leg = Math.floor(beat), t = Math.max(0, (beat - leg - 0.6) / 0.4);
  const wrap = value => value - Math.floor(value / members.length) * members.length;
  const from = members[path[wrap(leg)]], to = members[path[wrap(leg + 1)]], ease = t * t * (3 - 2 * t);
  return { x: from.x + (to.x - from.x) * ease, y: from.y + (to.y - from.y) * ease, z: from.z + (to.z - from.z) * ease };
}

/** Stand-in players who wander a little, so tracking is visible in the preview. */
export function previewCrowd(count, time = 0, spread = 90) {
  const members = Array.from({ length: Math.max(1, Math.round(count)) }, (_, i) => {
    const angle = i * 2.399963229728653 + 0.7, distance = spread * (0.45 + 0.55 * ((i * 0.6180339887498949 + 0.35) % 1));
    return {
      x: Math.cos(angle) * distance + Math.sin(time * 0.4 + i * 1.7) * 9,
      y: 0,
      z: Math.sin(angle) * distance + Math.cos(time * 0.33 + i * 2.3) * 9,
    };
  });
  const center = { x: 0, y: 0, z: 0 };
  for (const member of members) for (const axis of ['x', 'y', 'z']) center[axis] += member[axis] / members.length;
  const radius = Math.max(...members.map(member => Math.hypot(member.x - center.x, member.y - center.y, member.z - center.z)));
  // Order by resting bearing: live bearings could swap two players mid-glide.
  const bearing = members.map((_, i) => { const angle = i * 2.399963229728653 + 0.7; return Math.atan2(Math.sin(angle), Math.cos(angle)); });
  return { members, path: members.map((_, i) => i).sort((a, b) => bearing[a] - bearing[b]), center, radius };
}
