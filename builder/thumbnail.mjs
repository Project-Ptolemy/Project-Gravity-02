// Small dot renderings for the shape and template libraries.
export function drawThumbnail(canvas, points, { yaw = 0.6, pitch = 0.42, dot = 1.5, color } = {}) {
  const bounds = canvas.getBoundingClientRect();
  const width = bounds.width || canvas.width, height = bounds.height || canvas.height, dpr = Math.min(2, devicePixelRatio || 1);
  canvas.width = Math.round(width * dpr); canvas.height = Math.round(height * dpr);
  const context = canvas.getContext('2d');
  context.setTransform(dpr, 0, 0, dpr, 0, 0);
  if (!points.length) return;
  const sy = Math.sin(yaw), cy = Math.cos(yaw), sp = Math.sin(pitch), cp = Math.cos(pitch);
  const flat = points.map(p => ({ x: p.x * cy - p.z * sy, y: p.y * cp - (p.x * sy + p.z * cy) * sp, depth: (p.x * sy + p.z * cy) * cp + p.y * sp, color: p.color }));
  let left = Infinity, right = -Infinity, low = Infinity, high = -Infinity, near = -Infinity, far = Infinity;
  for (const p of flat) { left = Math.min(left, p.x); right = Math.max(right, p.x); low = Math.min(low, p.y); high = Math.max(high, p.y); near = Math.max(near, p.depth); far = Math.min(far, p.depth); }
  const scale = Math.min((width - 14) / Math.max(1, right - left), (height - 14) / Math.max(1, high - low));
  flat.sort((a, b) => a.depth - b.depth);
  for (const p of flat) {
    const front = near > far ? (p.depth - far) / (near - far) : 1, size = dot * (0.75 + front * 0.6);
    context.globalAlpha = 0.3 + front * 0.7;
    context.fillStyle = color || p.color;
    context.fillRect(width / 2 + (p.x - (left + right) / 2) * scale - size / 2, height / 2 - (p.y - (low + high) / 2) * scale - size / 2, size, size);
  }
  context.globalAlpha = 1;
}
