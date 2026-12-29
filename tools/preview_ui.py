"""Draw the in-game panels in a browser: python tools/preview_ui.py OUTPUT_FOLDER

Builds the real desktop and mobile UI.lua in the test fixture (needs Lune on PATH)
and writes desktop.html and mobile.html. Sizes, positions, lists, colours and text
follow the script. Fonts are stand-ins, so treat tight text fits as approximate.
"""
import html
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TEXT = {"TextLabel", "TextButton", "TextBox"}
BOXES = TEXT | {"Frame", "CanvasGroup", "ScrollingFrame", "ImageLabel", "ImageButton", "ViewportFrame"}
# Scripts may also set these enums by number.
X_BY_NUMBER, Y_BY_NUMBER = {0: "Left", 1: "Right", 2: "Center"}, {0: "Top", 1: "Center", 2: "Bottom"}
FLEX = {"Left": "flex-start", "Top": "flex-start", "Center": "center", "Right": "flex-end", "Bottom": "flex-end"}


def color(value, transparency=0):
    r, g, b = (round(v * 255) for v in value)
    return f"rgba({r},{g},{b},{1 - transparency:g})"


def length(scale, offset):
    # A percentage inside an auto-sized box would collapse the whole length.
    return f"calc({scale * 100:g}% + {offset:g}px)" if scale else f"{offset:g}px"


def node(item, inside=None, shown=False):
    if item["ClassName"] not in BOXES or not (item.get("Visible", True) or shown):
        return ""
    kids = item["children"]
    mods = {k["ClassName"]: k for k in kids if k["ClassName"].startswith("UI")}
    css = []
    sx, ox, sy, oy = item["Size"]
    auto = item.get("AutomaticSize", "None")
    css.append("width:" + ("max-content;min-width:" if auto in ("X", "XY") else "") + length(sx, ox))
    css.append("height:" + ("auto;min-height:" if auto in ("Y", "XY") else "") + length(sy, oy))
    px, qx, py, qy = item.get("Position", [0, 0, 0, 0])
    if inside == "grid" and not sy:  # counts towards an auto-sized parent's height
        css.append(f"grid-area:1/1;position:relative;margin-left:{length(px, qx)};margin-top:{length(py, qy)}")
    elif inside and inside != "grid":
        css.append("position:relative;flex-shrink:0")
    else:
        ax, ay = item.get("AnchorPoint", [0, 0])
        css.append(f"position:absolute;left:{length(px, qx)};top:{length(py, qy)};transform:translate({-ax * 100:g}%,{-ay * 100:g}%)")
    if item.get("BackgroundTransparency", 0) < 1:
        css.append("background:" + color(item.get("BackgroundColor3", [.64, .64, .65]), item.get("BackgroundTransparency", 0)))
    if "UICorner" in mods:
        s, o = mods["UICorner"].get("CornerRadius", [0, 8])
        css.append(f"border-radius:{'999px' if s >= .5 else f'{o:g}px'}")
    if "UIStroke" in mods:
        m = mods["UIStroke"]
        css.append(f"box-shadow:0 0 0 {m.get('Thickness', 1):g}px {color(m.get('Color', [0, 0, 0]), m.get('Transparency', 0) or 0)}")
    if "UIPadding" in mods:
        m = mods["UIPadding"]
        css.append("padding:" + " ".join(f"{m.get('Padding' + s, [0, 0])[1]:g}px" for s in ("Top", "Right", "Bottom", "Left")))
    if item.get("ZIndex"):
        css.append(f"z-index:{item['ZIndex']}")
    scroll = item["ClassName"] == "ScrollingFrame"
    if scroll:
        css.append("overflow:auto;scrollbar-width:none")
    elif item.get("ClipsDescendants") or item["ClassName"] == "CanvasGroup":
        css.append("overflow:hidden")
    layout = mods.get("UIListLayout")
    grid = mods.get("UIGridLayout")
    order = kids
    if layout or grid:
        by_name = (layout or grid).get("SortOrder", "Name") == "Name"
        order = sorted(kids, key=lambda k: k["Name"] if by_name else k.get("LayoutOrder", 0))
    if grid:
        cw, cx, ch, cy = grid["CellSize"]
        gap = grid.get("CellPadding", [0, 5, 0, 5])
        css.append(f"display:flex;flex-wrap:wrap;align-content:flex-start;gap:{gap[3]:g}px {length(gap[0], gap[1])}")
        order = [{**k, "Size": [cw, cx, ch, cy]} for k in order]
    elif layout:
        row = layout.get("FillDirection") == "Horizontal"
        h, v = FLEX[layout.get("HorizontalAlignment", "Left")], FLEX[layout.get("VerticalAlignment", "Top")]
        css.append(f"display:flex;flex-direction:{'row' if row else 'column'};gap:{layout.get('Padding', [0, 0])[1]:g}px;"
                   f"justify-content:{h if row else v};align-items:{v if row else h}")
    stacked = auto in ("Y", "XY") and not (layout or grid)
    if stacked:
        css.append("display:grid;align-items:start")
    body = ""
    if item["ClassName"] in TEXT:
        text, ghost = item.get("Text", ""), False
        if not text and item.get("PlaceholderText"):
            text, ghost = item["PlaceholderText"], True
        if text:
            safe = text.replace("<font color=", "<span data-c=").replace("</font>", "</span>") if item.get("RichText") else html.escape(text)
            safe = safe.replace('data-c="', 'style="color:')
            font = item.get("Font", "")
            weight = 700 if "Bold" in font or "Black" in font else 500 if "Medium" in font or "Semibold" in font else 400
            wrap = "pre-line" if item.get("TextWrapped") else "pre"
            across, down = item.get("TextXAlignment", "Center"), item.get("TextYAlignment", "Center")
            across, down = X_BY_NUMBER.get(across, across), Y_BY_NUMBER.get(down, down)
            place = "" if auto in ("X", "XY", "Y") else "position:absolute;inset:0;"
            place += "height:100%;" if auto == "X" else ""
            body = (f'<div class="t" style="{place}display:flex;align-items:{FLEX[down]};'
                    f'justify-content:{FLEX[across]};padding:inherit;white-space:{wrap};'
                    f'font:{weight} {item.get("TextSize", 14):g}px Hind,Inter,Segoe UI,sans-serif;'
                    f'color:{color(item.get("TextColor3", [.1, .1, .1]), .5 if ghost else 0)}"><span>{safe}</span></div>')
    scale = mods.get("UIScale")
    if scale and scale.get("Scale", 1) not in (0, 1) and not shown:
        css.append(f"zoom:{scale['Scale']:g}")
    content = "".join(node(k, bool(layout or grid) or ("grid" if stacked else None)) for k in order)
    if content and "UIPadding" in mods and not (layout or grid):
        m = mods["UIPadding"]  # children are placed inside the padded area
        inset = " ".join(f"{m.get('Padding' + side, [0, 0])[1]:g}px" for side in ("Top", "Right", "Bottom", "Left"))
        content = f'<div style="position:absolute;inset:{inset}">{content}</div>'
    return f'<div data-n="{html.escape(item["Name"])}" style="{html.escape(";".join(css), quote=True)}">{body}{content}</div>'


def main():
    out = Path(sys.argv[1] if len(sys.argv) > 1 else ".").resolve()
    out.mkdir(parents=True, exist_ok=True)
    run = subprocess.run(["lune", "run", "tools/test_luau.luau", "tools/dump_ui.lua"], cwd=ROOT, capture_output=True, text=True, encoding="utf-8")
    line = next((l for l in run.stdout.splitlines() if l.startswith("UITREE")), None)
    if not line:
        raise SystemExit(run.stdout[-1500:] + run.stderr[-1500:])
    for tree, pages in json.loads(line[6:]).items():
        w, h = (760, 500) if tree == "desktop" else (720, 340)
        cards = "".join(f'<figure><figcaption>{html.escape(name)}</figcaption><div class="w" style="width:{w}px;height:{h}px">'
                        + "".join(node(k) for k in root["children"]) + "</div></figure>" for name, root in pages.items())
        page = ('<!doctype html><meta charset="utf-8"><title>' + tree + '</title><style>*{box-sizing:border-box}body{margin:16px;background:#2b3138;'
                'display:flex;flex-wrap:wrap;gap:20px;align-items:flex-start}figure{margin:0}figcaption{font:12px sans-serif;color:#fff;margin-bottom:6px}'
                '.w{position:relative;overflow:hidden;background:#5d7387}.t>span{overflow:hidden}</style>' + cards)
        (out / f"{tree}.html").write_text(page, encoding="utf-8")
        print(out / f"{tree}.html")


if __name__ == "__main__":
    main()
