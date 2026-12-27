// Turn a picture or rendered text into an evenly spaced point cloud. Masks are
// plain arrays, so this file needs no canvas and can be tested offline.
export const MAX_RASTER_POINTS = 4096;

/** mask[y * width + x] is truthy inside the shape. Returns centered XY points. */
export function maskToPoints(mask, width, height, { count = 400, size = 60, outline = false } = {}) {
  if (!Number.isInteger(count) || count < 8 || count > MAX_RASTER_POINTS) throw new Error('Points must be a whole number from 8 to 4,096.');
  if (!Number.isFinite(size) || size < 1 || size > 1000) throw new Error('Longest side must be between 1 and 1,000 studs.');
  const inside = (x, y) => x >= 0 && y >= 0 && x < width && y < height && Boolean(mask[y * width + x]);
  const cells = [];
  let left = width, right = -1, top = height, bottom = -1;
  // Columns first: consecutive points stay within a letter, so a low debris
  // count thins every letter equally instead of dropping whole rows.
  for (let x = 0; x < width; x++) for (let y = 0; y < height; y++) {
    if (!inside(x, y) || outline && inside(x - 1, y) && inside(x + 1, y) && inside(x, y - 1) && inside(x, y + 1)) continue;
    cells.push([x, y]);
    left = Math.min(left, x); right = Math.max(right, x); top = Math.min(top, y); bottom = Math.max(bottom, y);
  }
  if (!cells.length) throw new Error('Nothing to draw. Try other text, or adjust the brightness cutoff.');
  // Keep cells at least "gap" apart; search for the gap that gives the count.
  const pick = gap => {
    const buckets = new Map(), kept = [], square = gap * gap;
    for (const [x, y] of cells) {
      const column = Math.floor(x / gap), row = Math.floor(y / gap);
      let clear = true;
      for (let i = column - 1; clear && i <= column + 1; i++) for (let j = row - 1; clear && j <= row + 1; j++) {
        for (const other of buckets.get(i * 65536 + j) || []) if ((other[0] - x) ** 2 + (other[1] - y) ** 2 < square) { clear = false; break; }
      }
      if (!clear) continue;
      const key = column * 65536 + row;
      if (!buckets.has(key)) buckets.set(key, []);
      buckets.get(key).push([x, y]); kept.push([x, y]);
    }
    return kept;
  };
  let points = cells;
  if (cells.length > count) {
    let low = 1, high = Math.max(width, height);
    points = null;
    for (let i = 0; i < 14; i++) {
      const gap = (low + high) / 2, kept = pick(gap);
      if (kept.length > count) low = gap; else { high = gap; points = kept; }
    }
    points ||= pick(high);
  }
  const scale = size / Math.max(1, right - left, bottom - top);
  return points.map(([x, y]) => ({ x: (x - (left + right) / 2) * scale, y: ((top + bottom) / 2 - y) * scale, z: 0 }));
}

/** RGBA pixels to a mask. "dark" keeps dark areas; transparent pixels never count. */
export function pixelsToMask(data, { cutoff = 50, dark = true } = {}) {
  const mask = new Uint8Array(data.length / 4), level = cutoff / 100 * 255;
  for (let i = 0; i < mask.length; i++) {
    const at = i * 4, light = 0.299 * data[at] + 0.587 * data[at + 1] + 0.114 * data[at + 2];
    mask[i] = data[at + 3] > 127 && (dark ? light <= level : light >= level) ? 1 : 0;
  }
  return mask;
}
