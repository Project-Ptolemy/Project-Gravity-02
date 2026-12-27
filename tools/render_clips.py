"""Render gallery/clips: one looping GIF and one still for every shipped shape.

  python tools/render_clips.py                    every shape (a few minutes)
  python tools/render_clips.py "Black Hole" Raigo just these

Needs Lune on PATH, Pillow and NumPy. The real shape modules run offline, so clips
show where parts are sent; Roblox collisions and network ownership are not simulated.
"""
import json
import os
import re
import shutil
import subprocess
import sys
import unicodedata
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).parent))
from shape_catalog import VIEWS  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "gallery" / "clips"
WIDTH, HEIGHT, FRAMES, FPS, PARTS = 360, 270, 48, 12, 400
PLAYERS = 5
BACKGROUND = (21, 22, 26)
# One muted base per category: (main, accent for every fifth part).
TINTS = {
    "server": ("#c9b7a6", "#e6cfae"), "disasters": ("#a9b8c9", "#d8dfe8"), "creatures": ("#b7a9c9", "#d9cfe6"),
    "cosmic": ("#93a9d6", "#e0c79c"), "machines": ("#b3b7bf", "#d9a98c"), "weapons": ("#c4a5a0", "#e3cbc2"),
    "structures": ("#b9ad99", "#d8cdb8"), "geometry": ("#9fb6cc", "#c4b3dc"), "anime": ("#d2a0ae", "#ecccd4"),
    "tools": ("#a8b3b8", "#d3d9dc"),
}
FACES = np.array(((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)))
NORMALS = np.array(((-1, 0, 0), (1, 0, 0), (0, -1, 0), (0, 1, 0), (0, 0, -1), (0, 0, 1)), float)
CORNERS = np.array([((i >> 2 & 1) - .5, (i >> 1 & 1) - .5, (i & 1) - .5) for i in range(8)])


def categories():
    """[(id, name, description, [shapes])] straight from the list the game reads."""
    source = (ROOT / "ShapeCategories.lua").read_text(encoding="utf-8")
    found = re.findall(r'\{ id = "(\w+)", name = "([^"]+)", desc = "([^"]+)", shapes = \{(.*?)\n\t\} \}', source, re.S)
    return [(i, n, d, re.findall(r'"([^"]+)"', body)) for i, n, d, body in found]


def slug(name):
    plain = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", plain.lower().replace("'", "")).strip("-")


def rotation(yaw, pitch):
    a, b, c, d = np.cos(yaw), np.sin(yaw), np.cos(pitch), np.sin(pitch)
    return np.array(((1, 0, 0), (0, c, -d), (0, d, c))) @ np.array(((a, 0, -b), (0, 1, 0), (b, 0, a)))


def rgb(value):
    return np.array([int(value[i:i + 2], 16) for i in (1, 3, 5)], float)


def sample(name):
    lune = shutil.which("lune")
    request = dict(name=name, parts=PARTS, time=2, mode="debris", frames=FRAMES, duration=FRAMES / FPS)
    run = subprocess.run([lune, "run", "tools/sample_shapes.luau", json.dumps(request)], cwd=ROOT,
                         capture_output=True, text=True, encoding="utf-8", timeout=300)
    if run.returncode:
        raise RuntimeError(f"{name}: {run.stderr[-600:]}")
    data = json.loads(run.stdout)
    return np.array(data["frames"]), np.array(data["sizes"])


def sample_server(names):
    """Server-wide shapes need a crowd, so they come from their own sampler."""
    run = subprocess.run([shutil.which("lune"), "run", "tools/sample_server.luau", *names], cwd=ROOT,
                         capture_output=True, text=True, encoding="utf-8", timeout=300)
    if run.returncode:
        raise RuntimeError(run.stderr[-600:])
    clips, towns = {}, {}
    for line in run.stdout.splitlines():
        if line.startswith("town;"):
            _, name, *blocks = line.split(";")
            towns[name] = [[float(v) for v in b.split(",")] for b in blocks]
        elif line.count("|") == 2:
            name, _, data = line.split("|")
            if name in names:
                clips.setdefault(name, []).append([[float(v) for v in p.split(",")] for p in data.split(";")])
    return {name: np.array(frames[:FRAMES]) for name, frames in clips.items()}, towns


def draw_town(draw, town, view, middle, scale):
    """The buildings a map-wide shape drapes over, as plain dark blocks behind the parts."""
    for x, z, half, deep, tall in sorted(town, key=lambda b: (view @ np.array((b[0], 0, b[1])))[2]):
        box = CORNERS * (half * 2, tall, deep * 2) + (x, tall / 2, z)
        at = box @ view.T - middle
        screen = np.stack((WIDTH / 2 + at[:, 0] * scale, HEIGHT / 2 - at[:, 1] * scale), -1)
        for f in range(6):
            if (view @ NORMALS[f])[2] > 0:
                fill = (52, 55, 64) if f == 3 else (38, 40, 47) if f in (0, 1) else (31, 33, 39)
                draw.polygon([tuple(p) for p in screen[FACES[f]]], fill=fill)


def render(job):
    name, category, frames, sizes, town = job
    if frames is None:
        frames, sizes = sample(name)
    server = category == "server"
    players = frames[:, -PLAYERS:] if server else None
    parts = frames[:, :-PLAYERS] if server else frames
    count = parts.shape[1]
    if sizes is None:
        sizes = np.array([((4, 2, 2), (6, 1, 4), (3, 3, 3), (8, 2, 4))[i % 4] for i in range(count)], float)
    yaw, pitch = np.radians(VIEWS.get(name, (28, 24) if server else (22, 15)))
    view = rotation(yaw, pitch)
    flat = frames.reshape(-1, 3) @ view.T
    low, high = np.percentile(flat, .5, axis=0), np.percentile(flat, 99.5, axis=0)
    if server:  # a shape may gather in one spot, but every player stays in view
        people = players.reshape(-1, 3) @ view.T
        low, high = np.minimum(low, people.min(axis=0)), np.maximum(high, people.max(axis=0))
    scale = min((WIDTH - 36) / max(high[0] - low[0], 6), (HEIGHT - 36) / max(high[1] - low[1], 6))
    middle = (low + high) / 2
    # Keep every part readable: at least 5px long, and never big enough to hide the shape.
    length = sizes.max(axis=1) * scale
    grow = (np.clip(length, 5, 13) / length)[:, None, None]
    spin = np.array([rotation(i * 2.399963, np.sin(i * 1.73) * .5) for i in range(count)])
    corners = np.einsum("nij,ncj->nci", view @ spin, CORNERS[None] * sizes[:, None] * grow)
    normals = np.einsum("nij,fj->nfi", view @ spin, NORMALS)
    light = .5 + .5 * np.clip(normals @ np.array((-.35, .8, .5)), 0, 1)
    main, accent = map(rgb, TINTS[category])
    base = np.where((np.arange(count) % 5 == 2)[:, None], accent, main)
    images = []
    for frame in range(FRAMES):
        image = Image.new("RGB", (WIDTH, HEIGHT), BACKGROUND)
        draw = ImageDraw.Draw(image)
        draw_town(draw, town, view, middle, scale)
        at = parts[frame] @ view.T - middle
        near = np.clip((at[:, 2] - (low[2] - middle[2])) / max(high[2] - low[2], 1), 0, 1)
        points = (at[:, None] + corners)
        screen = np.stack((WIDTH / 2 + points[..., 0] * scale, HEIGHT / 2 - points[..., 1] * scale), -1)
        for i in np.argsort(at[:, 2]):
            for f in range(6):
                if normals[i, f, 2] > 0:
                    # Fade distant parts and step the shades, which keeps the GIF small.
                    shade = round((light[i, f] * (.5 + .5 * near[i])) * 9) / 9
                    color = tuple(int(b + (c - b) * shade) for b, c in zip(BACKGROUND, base[i]))
                    draw.polygon([tuple(p) for p in screen[i, FACES[f]]], fill=color)
        if server:
            for p in players[frame] @ view.T - middle:
                x, y = WIDTH / 2 + p[0] * scale, HEIGHT / 2 - p[1] * scale
                draw.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(236, 112, 99), outline=BACKGROUND)
        images.append(image)
    palette = images[FRAMES // 2].quantize(48, dither=Image.Dither.NONE)
    encoded = [i.quantize(palette=palette, dither=Image.Dither.NONE) for i in images]
    file = OUT / slug(name)
    encoded[0].save(file.with_suffix(".gif"), save_all=True, append_images=encoded[1:], duration=80, loop=0, optimize=False, disposal=1)
    images[FRAMES // 2].save(file.with_suffix(".webp"), quality=78)
    moved = float(np.linalg.norm(parts[FRAMES // 3] - parts[0], axis=1).mean())
    return name, file.with_suffix(".gif").stat().st_size, moved


def main():
    wanted = set(sys.argv[1:])
    listed = [(name, group[0]) for group in categories() for name in group[3]]
    unknown = wanted - {name for name, _ in listed}
    if unknown:
        raise SystemExit("Unknown shape: " + ", ".join(sorted(unknown)))
    chosen = [item for item in listed if not wanted or item[0] in wanted]
    OUT.mkdir(parents=True, exist_ok=True)
    crowd = [name for name, category in chosen if category == "server"]
    clips, towns = sample_server(crowd) if crowd else ({}, {})
    jobs = [(name, category, clips.get(name), None, towns.get(name, ())) for name, category in chosen]
    total, still = 0, []
    with ProcessPoolExecutor(max(1, min(3, (os.cpu_count() or 2) - 1))) as pool:
        for done, (name, size, moved) in enumerate(pool.map(render, jobs), 1):
            total += size
            if moved < .5:
                still.append(name)
            print(f"{done}/{len(jobs)} {name} {size // 1024} KB", flush=True)
    print(f"{len(jobs)} clips, {total / 1048576:.1f} MB. Barely moving: {', '.join(still) or 'none'}")


if __name__ == "__main__":
    main()
