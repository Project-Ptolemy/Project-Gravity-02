"""Write gallery/index.html and the homepage's category cards from ShapeCategories.lua.

  python tools/build_gallery.py           rewrite both pages
  python tools/build_gallery.py --check   fail if they are out of date or a clip is missing

Run tools/render_clips.py first when shapes were added or changed.
"""
import html
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from render_clips import OUT, ROOT, categories, slug  # noqa: E402
from shape_catalog import CAPTIONS  # noqa: E402

GALLERY, HOME = ROOT / "gallery" / "index.html", ROOT / "index.html"
COVERS = {"server": "Dragon Dance", "disasters": "Tsunami", "creatures": "Phoenix Ascendant", "cosmic": "Black Hole v2", "machines": "Astral Clockwork",
          "weapons": "Ragnarok Hammer", "structures": "Void Cathedral", "geometry": "Torus Knot", "anime": "Goro Goro no Mi", "tools": "Mech Suit"}
BRAND = '<svg viewBox="0 0 30 32" fill="none" aria-hidden="true"><path d="m15 2 12 7-12 7L3 9Z M3 16l12 7 12-7M3 23l12 7 12-7" stroke="currentColor" stroke-width="2.3" stroke-linejoin="round"/></svg>'


def caption(name):
    """The catalog's line, or the comment that opens the shape's own file."""
    if name in CAPTIONS:
        return CAPTIONS[name]
    first = (ROOT / "shapes" / f"{name}.lua").read_text(encoding="utf-8").splitlines()[0]
    if not first.startswith("-- "):
        raise SystemExit(f"{name} needs a caption: open its file with a one-line comment.")
    return first[3:].rstrip(".")


def gallery(groups):
    e, total = html.escape, sum(len(g[3]) for g in groups)
    icon = re.search(r'<link rel="icon"[^\n]*', HOME.read_text(encoding="utf-8"))[0]
    chips = f'<button type="button" data-category="all" aria-pressed="true">All {total}</button>' + "".join(
        f'<button type="button" data-category="{i}" aria-pressed="false">{e(n)}</button>' for i, n, _, _ in groups)
    sections = []
    for ident, name, about, shapes in groups:
        cards = "\n".join(
            f'        <article class="card"><img src="clips/{slug(s)}.webp" data-still="clips/{slug(s)}.webp" data-gif="clips/{slug(s)}.gif" alt="{e(s)} formation in motion" width="360" height="270" loading="lazy">'
            f'<div><h3>{e(s)}</h3><p>{e(caption(s))}</p></div></article>' for s in shapes)
        sections.append(f'''    <section class="category" id="{ident}" aria-labelledby="{ident}-title">
      <div class="section-head"><div><h2 id="{ident}-title">{e(name)}</h2><p>{e(about)}</p></div></div>
      <div class="grid">
{cards}
      </div>
    </section>''')
    return f'''<!doctype html>
<html lang="en">
<!-- Written by tools/build_gallery.py. Change the script, not this file. -->
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="theme-color" content="#151618">
  <meta name="description" content="Watch all {total} Project Gravity shapes move, sorted by category.">
  <title>Shape gallery · Project Gravity</title>
  {icon}
  <link rel="stylesheet" href="../assets/site.css">
  <script src="gallery.js" defer></script>
</head>
<body>
  <a class="skip" href="#shapes">Skip to shapes</a>
  <header class="topbar shell">
    <a class="brand" href="../">{BRAND}Project Gravity</a>
    <nav aria-label="Main navigation"><a href="./" aria-current="page">Shapes</a><a href="../builder/">Shape builder</a><a href="../guide/">Plugin guide</a><a href="https://github.com/Project-Ptolemy/Project-Gravity-02">GitHub</a></nav>
  </header>
  <main class="shell">
    <div class="gallery-head"><h1>Every shape, moving</h1><p>All {total} shapes, recorded from the real modules with synthetic debris. Red dots stand for players. In game, collisions and the parts around you change the look.</p></div>
    <div class="toolbar">
      <div class="toolbar-row"><input id="search" type="search" placeholder="Search shapes" aria-label="Search shapes" autocomplete="off"><button class="button" id="play" type="button">Pause all</button></div>
      <div class="chips" id="categories" role="group" aria-label="Category">{chips}</div>
    </div>
    <div id="shapes" style="scroll-margin-top:120px">
{chr(10).join(sections)}
    <p class="empty" id="empty" hidden>No shape matches that search.</p>
    </div>
  </main>
  <footer class="footer shell"><span>Project Gravity</span><nav aria-label="Footer navigation"><a href="../">Home</a><a href="../builder/">Shape builder</a><a href="../guide/">Plugin guide</a></nav></footer>
</body>
</html>
'''


def home(groups):
    cards = "\n".join(
        f'        <a class="card" href="gallery/#{i}"><img src="gallery/clips/{slug(COVERS[i])}.gif" alt="{html.escape(COVERS[i])} formation" width="360" height="270" loading="lazy">'
        f'<div><h3>{html.escape(n)}</h3><p>{len(s)} shapes. {html.escape(d)}</p></div></a>' for i, n, d, s in groups)
    text = HOME.read_text(encoding="utf-8")
    text, count = re.subn(r"(<!-- categories -->\n).*?( *<!-- /categories -->)", lambda m: m[1] + cards + "\n" + m[2], text, flags=re.S)
    text = re.sub(r'(<span data-total>)\d+', rf"\g<1>{sum(len(g[3]) for g in groups)}", text)
    assert count == 1, "index.html lost its category markers"
    return text


def main():
    groups = categories()
    pages = {GALLERY: gallery(groups), HOME: home(groups)}
    if "--check" in sys.argv:
        missing = [s for g in groups for s in g[3] for kind in (".gif", ".webp") if not (OUT / slug(s)).with_suffix(kind).is_file()]
        stale = [str(p.relative_to(ROOT)) for p, text in pages.items() if not p.is_file() or p.read_text(encoding="utf-8") != text]
        if missing or stale:
            raise SystemExit(f"Missing clips: {sorted(set(missing))}\nOut of date: {stale}\nRun tools/render_clips.py and tools/build_gallery.py.")
        print(f"Gallery matches {sum(len(g[3]) for g in groups)} shapes.")
        return
    for path, text in pages.items():
        path.write_text(text, encoding="utf-8", newline="\n")
        print(path.relative_to(ROOT))


if __name__ == "__main__":
    main()
