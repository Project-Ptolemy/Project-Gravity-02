"""Render docs/media/server: motion GIFs and a contact sheet of the server-wide shapes.

python tools/preview_server.py   (needs Lune on PATH and Pillow)
"""
import math
import subprocess
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "docs/media/server"
PLAYERS = 5
W, H = 400, 270
COLORS = ["#d4ef9d", "#b8a4ff", "#79d9ea", "#ffc98a", "#f28faf"]


def font(size):
    for name in ("segoeui.ttf", "DejaVuSans.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def project(p, scale):
    x, y, z = p
    yaw, pitch = 0.6, 0.42
    a = x * math.cos(yaw) - z * math.sin(yaw)
    b = x * math.sin(yaw) + z * math.cos(yaw)
    return (W / 2 + a * scale, H * 0.62 - (y * math.cos(pitch) - b * math.sin(pitch)) * scale, b)


def panel(name, points, scale):
    image = Image.new("RGB", (W, H), "#141814")
    draw = ImageDraw.Draw(image)
    for g in range(-300, 301, 60):
        for a, b in (((g, 0, -300), (g, 0, 300)), ((-300, 0, g), (300, 0, g))):
            draw.line([project(a, scale)[:2], project(b, scale)[:2]], fill="#222820")
    parts, players = points[:-PLAYERS], points[-PLAYERS:]
    items = [(*project(p, scale), COLORS[i % PLAYERS], 1.7) for i, p in enumerate(parts)]
    items += [(*project(p, scale), "#ff5a5a", 4) for p in players]
    for x, y, _, color, r in sorted(items, key=lambda i: -i[2]):
        draw.rectangle([x - r, y - r, x + r, y + r], fill=color)
    draw.text((12, 9), name, fill="#eceee7", font=font(15))
    return image


def main():
    run = subprocess.run(["lune", "run", "tools/sample_server.luau"], cwd=ROOT, capture_output=True, text=True, encoding="utf-8")
    if run.returncode:
        raise SystemExit(run.stderr)
    shapes = {}
    for line in run.stdout.splitlines():
        if line.count("|") == 2:
            name, _, data = line.split("|")
            shapes.setdefault(name, []).append([tuple(map(float, p.split(","))) for p in data.split(";")])
    OUT.mkdir(parents=True, exist_ok=True)
    names = list(shapes)
    scales = {}
    for name in names:
        reach = max(abs(v) for frame in shapes[name] for p in frame for v in (p[0], p[1] * 1.1, p[2]))
        scales[name] = 165 / max(reach, 200)
    cols = 3
    rows = math.ceil(len(names) / cols)
    sheet = Image.new("RGB", (W * cols, H * rows), "#141814")
    for i, name in enumerate(names):
        sheet.paste(panel(name, shapes[name][37], scales[name]), (i % cols * W, i // cols * H))
    sheet.save(OUT / "contact.png", optimize=True)
    for part in range(0, len(names), 6):
        group, frames = names[part:part + 6], []
        for f in range(len(shapes[group[0]])):
            image = Image.new("RGB", (W * 3, H * math.ceil(len(group) / 3)), "#141814")
            for i, name in enumerate(group):
                image.paste(panel(name, shapes[name][f], scales[name]), (i % 3 * W, i // 3 * H))
            frames.append(image.quantize(48))
        frames[0].save(OUT / f"motion-{part // 6 + 1:02}.gif", save_all=True, append_images=frames[1:], duration=83, loop=0, optimize=True)
    print(f"{len(names)} shapes rendered to {OUT}")


if __name__ == "__main__":
    main()
