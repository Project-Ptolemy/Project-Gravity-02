import { createLayer, createProject, normalizeProject } from './model.mjs';

const GREEN = '#a6c3e5', VIOLET = '#b8a4ff', SKY = '#79d9ea', AMBER = '#ffc98a', PINK = '#f28faf', RED = '#ff7d66', WHITE = '#e8ebf0';
export const TEMPLATE_GROUPS = Object.freeze([
  { id: 'server', name: 'Whole server' }, { id: 'cosmic', name: 'Cosmic' }, { id: 'disaster', name: 'Disasters' },
  { id: 'machine', name: 'Machines' }, { id: 'symbol', name: 'Symbols' }, { id: 'curve', name: 'Curves' },
]);
// Each layer is [type, name, settings]. Positions are studs from the target.
const TEMPLATES = [
  { id: 'halo-everyone', group: 'server', name: 'Halo for Everyone', text: 'A tilted halo and crown over every player.', parts: 256, players: { mode: 'each', lift: 0 }, layers: [
    ['ring', 'Halo', { radius: 7, spin: 60, position: { y: 9 }, rotation: { x: 12 }, color: AMBER }],
    ['star', 'Crown', { radius: 5, inner: 40, spin: -40, rotation: { x: 90 }, position: { y: 13 }, color: WHITE }]] },
  { id: 'cage-match', group: 'server', name: 'Cage Match', text: 'Locks each player inside spinning bars.', parts: 1024, players: { mode: 'each' }, layers: [
    ['cylinder', 'Bars', { radius: 12, height: 26, spin: 35, position: { y: 6 }, color: SKY, weight: 3 }],
    ['ring', 'Top rim', { radius: 12, position: { y: 19 }, spin: -60, color: VIOLET }],
    ['ring', 'Bottom rim', { radius: 12, position: { y: -6 }, spin: -60, color: VIOLET }]] },
  { id: 'server-dome', group: 'server', name: 'Server Dome', text: 'One dome that stretches until everyone is inside.', parts: 2048, players: { mode: 'surround', padding: 40 }, layers: [
    ['dome', 'Shell', { radius: 90, spin: 6, position: { y: -4 }, color: SKY, weight: 4 }],
    ['ring', 'Foundation', { radius: 90, spin: -20, position: { y: -2 }, color: VIOLET }]] },
  { id: 'roaming-twister', group: 'server', name: 'Roaming Twister', text: 'A tornado that visits every player in turn.', parts: 1024, players: { mode: 'visit', hold: 5 }, layers: [
    ['vortex', 'Funnel', { radius: 34, height: 100, inner: 12, turns: 2, sides: 5, spin: 190, position: { y: 46 }, color: WHITE, weight: 4 }],
    ['disc', 'Dust', { radius: 26, inner: 30, height: 6, spin: 110, position: { y: -2 }, color: AMBER }]] },
  { id: 'planet-parade', group: 'server', name: 'Planet Parade', text: 'Each player gets a different planet overhead.', parts: 1024, players: { mode: 'layers', lift: 18 }, layers: [
    ['sphere', 'Sun', { radius: 11, position: { y: 0 }, pulse: 6, pulseSpeed: 0.4, color: AMBER }],
    ['torus', 'Ringworld', { radius: 13, tube: 2, position: { y: 0 }, rotation: { x: 24 }, spin: 50, color: VIOLET }],
    ['sphere', 'Ice giant', { radius: 9, position: { y: 0 }, spin: 40, color: SKY }],
    ['sphere', 'Red planet', { radius: 7, position: { y: 0 }, spin: -40, color: RED }]] },
  { id: 'orbital-strike', group: 'server', name: 'Orbital Strike', text: 'A beam and shockwave that moves from player to player.', parts: 1024, players: { mode: 'visit', hold: 3 }, layers: [
    ['cylinder', 'Beam', { radius: 4, height: 240, position: { y: 118 }, spin: 240, color: RED, weight: 3 }],
    ['ring', 'Shockwave', { radius: 26, position: { y: 1 }, pulse: 70, pulseSpeed: 0.7, color: AMBER }],
    ['gear', 'Satellite', { radius: 20, height: 5, position: { y: 240 }, spin: 60, color: WHITE }]] },
  { id: 'orbit', group: 'cosmic', name: 'Orbit Bloom', text: 'A living core with three crossing orbits.' },
  { id: 'solar', group: 'cosmic', name: 'Solar System', text: 'A sun, two orbits and a planet.' },
  { id: 'galaxy', group: 'cosmic', name: 'Spiral Galaxy', text: 'Three arms, a dust disc and a bright bulge.', parts: 1024, layers: [
    ['vortex', 'Arms', { radius: 62, height: 0, inner: 8, sides: 3, turns: 0.9, spin: 16, scatter: 2, color: SKY, weight: 4 }],
    ['disc', 'Dust', { radius: 58, height: 5, spin: 11, color: VIOLET, weight: 2 }],
    ['sphere', 'Bulge', { radius: 9, fill: true, spin: 30, scale: { y: 0.6 }, color: AMBER, weight: 1.5 }]] },
  { id: 'black-hole', group: 'cosmic', name: 'Event Horizon', text: 'An accretion disc bent over a dark sphere.', parts: 1024, layers: [
    ['sphere', 'Horizon', { radius: 12, color: VIOLET, spin: 5 }],
    ['disc', 'Accretion disc', { radius: 52, inner: 36, height: 2, spin: 70, rotation: { x: 8 }, color: AMBER, weight: 4 }],
    ['ring', 'Lensed light', { radius: 20, rotation: { x: 90 }, spin: 0, spinZ: 60, color: WHITE }]] },
  { id: 'supernova', group: 'cosmic', name: 'Supernova', text: 'Shells that swell and tumble out of step.', parts: 1024, layers: [
    ['sphere', 'Core', { radius: 9, fill: true, pulse: 30, pulseSpeed: 0.6, color: WHITE }],
    ['sphere', 'Inner shell', { radius: 26, pulse: 35, pulseSpeed: 0.3, spinX: 20, color: AMBER, weight: 2 }],
    ['sphere', 'Outer shell', { radius: 46, pulse: 25, pulseSpeed: 0.3, pulsePhase: 120, spinZ: -14, color: RED, weight: 3 }]] },
  { id: 'tornado', group: 'disaster', name: 'Tornado', text: 'A wide funnel over a ring of debris.', parts: 1024, layers: [
    ['vortex', 'Funnel', { radius: 40, height: 110, inner: 10, sides: 4, turns: 2, spin: 200, scatter: 1.5, position: { y: 50 }, color: WHITE, weight: 4 }],
    ['disc', 'Debris', { radius: 30, inner: 25, height: 8, spin: 120, position: { y: -2 }, color: AMBER }]] },
  { id: 'tidal-wave', group: 'disaster', name: 'Tidal Sheet', text: 'A sea surface with rolling waves.', parts: 1024, layers: [
    ['disc', 'Sea', { radius: 80, spin: 0, wave: 9, waveSpeed: 0.4, waveCount: 5, position: { y: 4 }, color: SKY, weight: 4 }]] },
  { id: 'meteor', group: 'disaster', name: 'Circling Meteor', text: 'A burning rock with a long tail.', parts: 640, layers: [
    ['sphere', 'Rock', { radius: 8, orbitRadius: 70, orbitSpeed: 60, spinX: 90, color: RED, weight: 2 }],
    ['sphere', 'Fire', { radius: 6, scatter: 3, orbitRadius: 70, orbitSpeed: 60, orbitPhase: -10, color: AMBER }],
    ['sphere', 'Smoke', { radius: 5, scatter: 6, orbitRadius: 70, orbitSpeed: 60, orbitPhase: -22, color: WHITE }]] },
  { id: 'clockwork', group: 'machine', name: 'Clockwork', text: 'Two meshed gears and a drive shaft.', parts: 1024, layers: [
    ['gear', 'Large gear', { radius: 30, sides: 16, inner: 82, spin: 20, color: AMBER, weight: 2 }],
    ['gear', 'Small gear', { radius: 16, sides: 8, inner: 74, spin: -40, position: { x: 44 }, phase: 22, color: SKY }],
    ['cylinder', 'Shaft', { radius: 4, height: 30, spin: 20, color: WHITE, weight: 0.7 }]] },
  { id: 'reactor', group: 'machine', name: 'Reactor', text: 'Coils around a pulsing core.', parts: 1024, layers: [
    ['sphere', 'Plasma', { radius: 10, pulse: 16, pulseSpeed: 0.8, color: SKY }],
    ['knot', 'Coil', { radius: 26, inner: 32, cyclesA: 1, cyclesB: 12, tube: 0, spin: 20, color: AMBER, weight: 3 }],
    ['ring', 'Housing', { radius: 38, flowSpeed: 40, spin: 0, color: VIOLET }]] },
  { id: 'portal', group: 'machine', name: 'Portal', text: 'An upright gate with a turning surface.', parts: 1024, layers: [
    ['torus', 'Frame', { radius: 28, tube: 3, rotation: { x: 90 }, spin: 0, position: { y: 28 }, color: VIOLET, weight: 3 }],
    ['vortex', 'Surface', { radius: 25, height: 0, inner: 2, sides: 5, turns: 0.6, rotation: { x: 90 }, spin: 0, spinZ: 45, position: { y: 28 }, color: SKY, weight: 2 }]] },
  { id: 'heart', group: 'symbol', name: 'Beating Heart', text: 'A large heart with a steady pulse.', parts: 320, layers: [
    ['heart', 'Heart', { radius: 30, tube: 1.5, pulse: 12, pulseSpeed: 1.1, position: { y: 30 }, color: PINK, weight: 2 }],
    ['heart', 'Inner heart', { radius: 17, pulse: 16, pulseSpeed: 1.1, position: { y: 31 }, color: RED }]] },
  { id: 'pentagram', group: 'symbol', name: 'Star Seal', text: 'A star inside two counter-turning rings.', parts: 640, layers: [
    ['star', 'Star', { radius: 30, inner: 38.2, rotation: { x: 90 }, spin: 0, color: RED, weight: 2 }],
    ['ring', 'Inner ring', { radius: 31, spin: 18, color: AMBER }],
    ['flower', 'Outer ring', { radius: 42, inner: 88, sides: 24, spin: -18, color: VIOLET, weight: 1.5 }]] },
  { id: 'lotus', group: 'symbol', name: 'Lotus', text: 'Stacked petals that open and close.', parts: 1024, layers: [
    ['flower', 'Lower petals', { radius: 42, inner: 20, sides: 8, pulse: 8, pulseSpeed: 0.25, position: { y: 6 }, color: PINK, weight: 2 }],
    ['flower', 'Middle petals', { radius: 31, inner: 20, sides: 8, phase: 22, pulse: 10, pulseSpeed: 0.25, position: { y: 13 }, color: VIOLET, weight: 1.6 }],
    ['flower', 'Upper petals', { radius: 20, inner: 20, sides: 6, pulse: 12, pulseSpeed: 0.25, position: { y: 20 }, color: WHITE }],
    ['sphere', 'Seed', { radius: 5, position: { y: 24 }, color: AMBER, weight: 0.5 }]] },
  { id: 'helix', group: 'curve', name: 'Double Helix', text: 'Two strands between two halos.' },
  { id: 'trefoil', group: 'curve', name: 'Trefoil Knot', text: 'A thick knot turning on two axes.', parts: 1024, layers: [
    ['knot', 'Knot', { radius: 28, inner: 42, cyclesA: 2, cyclesB: 3, tube: 3, spin: 20, spinX: 12, color: GREEN }]] },
  { id: 'mobius', group: 'curve', name: 'Möbius Strip', text: 'A band with a single side.', parts: 1024, layers: [
    ['mobius', 'Strip', { radius: 34, width: 18, spin: 18, rotation: { x: 20 }, color: SKY }]] },
  { id: 'weave', group: 'curve', name: 'Light Weave', text: 'Two looping curves threaded together.', parts: 1024, layers: [
    ['lissajous', 'First thread', { width: 80, height: 60, depth: 60, cyclesA: 3, cyclesB: 4, spin: 14, position: { y: 32 }, color: VIOLET }],
    ['lissajous', 'Second thread', { width: 80, height: 60, depth: 60, cyclesA: 5, cyclesB: 4, spin: -14, position: { y: 32 }, color: GREEN }]] },
];
export const TEMPLATE_LIST = Object.freeze(TEMPLATES.map(({ id, group, name, text, players }) => Object.freeze({ id, group, name, text, mode: players?.mode || 'core' })));

export function createTemplate(id) {
  const template = TEMPLATES.find(item => item.id === id);
  if (!template?.layers) return createProject(id);
  const layers = template.layers.map(([type, name, settings]) => createLayer(type, { name, ...settings }));
  const main = layers[0], reach = main.type === 'lissajous' ? 'width' : 'radius';
  return normalizeProject({
    version: 1, name: template.name, parts: template.parts, layers, players: template.players,
    controls: [
      { id: 'main-size', name: `${main.name} size`, layerId: main.id, property: reach, min: 1, max: Math.max(60, main[reach] * 2), default: main[reach] },
      { id: 'main-spin', name: `${main.name} spin`, layerId: main.id, property: 'spin', min: -360, max: 360, default: main.spin },
    ],
  });
}
