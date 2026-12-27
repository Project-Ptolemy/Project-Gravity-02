// The live formation on the homepage, drawn with the builder's own sampler.
import { prepareProject, sampleProject } from '../builder/model.mjs';
import { previewCrowd } from '../builder/crowd.mjs';
import { createTemplate } from '../builder/templates.mjs';

const canvas = document.getElementById('stage'), picker = document.getElementById('stage-shapes'), link = document.getElementById('stage-link');
const context = canvas.getContext('2d'), still = matchMedia('(prefers-reduced-motion: reduce)');
let project, extent, yaw = 0.6, drag = null, visible = true, started = performance.now();

function choose(id) {
  const template = createTemplate(id);
  template.parts = Math.min(900, Math.max(500, template.parts));
  project = prepareProject(template);
  const points = [0, 1.5, 3].flatMap(time => sampleProject(project, time, {}, template.players ? previewCrowd(5, time, 70) : null));
  // Leave out the few farthest points, so one stray part cannot shrink the view.
  const at = axis => { const sorted = points.map(axis).sort((a, b) => a - b); return [sorted[Math.floor(sorted.length * 0.01)], sorted[Math.floor(sorted.length * 0.99)]]; };
  const [low, high] = at(p => p.y);
  extent = { y: (low + high) / 2, height: high - low, radius: at(p => Math.hypot(p.x, p.z))[1], players: Boolean(template.players) };
  for (const button of picker.querySelectorAll('button')) button.setAttribute('aria-pressed', button.dataset.template === id);
  link.href = `builder/?template=${id}`;
  if (still.matches) draw(1);
}
function draw(time) {
  const width = canvas.clientWidth, height = canvas.clientHeight, dpr = Math.min(2, devicePixelRatio || 1);
  if (canvas.width !== Math.round(width * dpr)) { canvas.width = Math.round(width * dpr); canvas.height = Math.round(height * dpr); }
  context.setTransform(dpr, 0, 0, dpr, 0, 0);
  context.clearRect(0, 0, width, height);
  const crowd = extent.players ? previewCrowd(5, time, 70) : null, angle = yaw + (still.matches ? 0 : time * 0.12);
  const sy = Math.sin(angle), cy = Math.cos(angle), sp = Math.sin(0.38), cp = Math.cos(0.38);
  const scale = Math.min(width * 0.46 / extent.radius, height * 0.88 / (extent.height * cp + extent.radius * 2 * sp));
  const flat = p => { const depth = p.x * sy + p.z * cy, y = p.y - extent.y; return { x: width / 2 + (p.x * cy - p.z * sy) * scale, y: height / 2 - (y * cp - depth * sp) * scale, near: Math.max(0, Math.min(1, 0.5 + depth / extent.radius / 2)), color: p.color }; };
  const points = sampleProject(project, time, {}, crowd).map(flat).sort((a, b) => a.near - b.near);
  for (const p of points) {
    const size = 2 + p.near * 2.4;
    context.globalAlpha = 0.3 + p.near * 0.7; context.fillStyle = p.color;
    context.fillRect(p.x - size / 2, p.y - size / 2, size, size);
  }
  context.globalAlpha = 1; context.fillStyle = '#ec7063';
  for (const member of crowd?.members || []) { const p = flat(member); context.beginPath(); context.arc(p.x, p.y, 4, 0, 7); context.fill(); }
}
function frame(now) {
  if (still.matches) return;
  if (visible && !document.hidden) draw((now - started) / 1000);
  requestAnimationFrame(frame);
}
picker.onclick = event => { const button = event.target.closest('[data-template]'); if (button) choose(button.dataset.template); };
canvas.onpointerdown = event => { drag = event.clientX; canvas.setPointerCapture(event.pointerId); };
canvas.onpointermove = event => { if (drag === null) return; yaw += (event.clientX - drag) * 0.008; drag = event.clientX; if (still.matches) draw(1); };
canvas.onpointerup = canvas.onpointercancel = () => { drag = null; };
new IntersectionObserver(([entry]) => { visible = entry.isIntersecting; }).observe(canvas);
addEventListener('resize', () => { if (still.matches) draw(1); });
still.addEventListener('change', () => { if (still.matches) draw(1); else requestAnimationFrame(frame); });
choose('galaxy');
requestAnimationFrame(frame);

const copy = document.getElementById('copy-loader');
copy.onclick = async () => {
  try { await navigator.clipboard.writeText(document.getElementById('loader').textContent); copy.textContent = 'Copied'; }
  catch { getSelection().selectAllChildren(document.getElementById('loader')); copy.textContent = 'Press Ctrl+C'; }
  setTimeout(() => { copy.textContent = 'Copy'; }, 2000);
};
