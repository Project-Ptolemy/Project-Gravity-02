import { FLOW_LAYER_TYPES, PROPERTY_DEFS } from './model.mjs';

// Every property a preset may touch. Applying one first returns these to rest,
// so presets replace each other instead of piling up.
export const MOTION_PROPERTIES = Object.freeze([
  'spin', 'spinX', 'spinZ', 'timeScale', 'timeOffset', 'pulse', 'pulseSpeed', 'pulsePhase',
  'wave', 'waveSpeed', 'waveCount', 'wavePhase', 'flowSpeed',
  'partMoveX', 'partMoveY', 'partMoveZ', 'partMoveSpeed', 'partMoveSpread', 'partMovePhase', 'partMovePhaseY', 'partMovePhaseZ',
  'orbitRadius', 'orbitAspect', 'orbitSpeed', 'orbitTiltX', 'orbitTiltZ', 'orbitPhase', 'bobAmount', 'bobSpeed', 'bobPhase',
]);
export const MOTION_PRESETS = Object.freeze([
  { id: 'still', name: 'Still', description: 'No movement', values: {} },
  { id: 'spin', name: 'Spin', description: 'A steady turn', values: { spin: 40 } },
  { id: 'tumble', name: 'Tumble', description: 'Turning on every axis', values: { spin: 32, spinX: 21, spinZ: 13 } },
  { id: 'flow', name: 'Flow', description: 'Parts run along the outline', values: { flowSpeed: 25 }, fallback: { spin: 60 } },
  { id: 'breathe', name: 'Breathe', description: 'Grows and shrinks', values: { pulse: 18, pulseSpeed: 0.25, spin: 8 } },
  { id: 'heartbeat', name: 'Heartbeat', description: 'A quick, strong pulse', values: { pulse: 12, pulseSpeed: 1.2 } },
  { id: 'float', name: 'Float', description: 'Drifts up and down', values: { bobAmount: 6, bobSpeed: 0.2, spin: 6 } },
  { id: 'ripple', name: 'Ripple', description: 'Waves roll through it', values: { wave: 5, waveSpeed: 0.5, waveCount: 4 } },
  { id: 'orbit', name: 'Orbit', description: 'Circles the center', values: { orbitRadius: 45, orbitSpeed: 45, spin: 30 } },
  { id: 'swarm', name: 'Swarm', description: 'Each part buzzes on its own', values: { partMoveX: 4, partMoveY: 4, partMoveZ: 4, partMoveSpeed: 0.6, partMoveSpread: 13, partMovePhaseZ: 180, spin: 12 } },
  { id: 'storm', name: 'Storm', description: 'Fast, rough and restless', values: { spin: 170, wave: 6, waveSpeed: 0.8, waveCount: 3, pulse: 10, pulseSpeed: 0.7 } },
]);
export function motionPresetValues(type, id) {
  const preset = MOTION_PRESETS.find(item => item.id === id);
  if (!preset) throw new Error('Unknown motion preset.');
  const values = Object.fromEntries(MOTION_PROPERTIES.map(property => [property, property === 'spin' ? 0 : PROPERTY_DEFS[property].default]));
  return Object.assign(values, preset.fallback && !FLOW_LAYER_TYPES.includes(type) ? preset.fallback : preset.values);
}
