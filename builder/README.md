# Web shape builder

[Open the builder](index.html) from the repository's
[main homepage](../index.html). The [plugin guide](../guide/index.html) is a
separate page. The editor is plain HTML, CSS and
JavaScript modules. Its 3D preview uses Canvas; no framework, package installation
or build step is needed to use or serve it.

## On a phone or tablet

Use the bottom bar to switch between **Preview**, **Layers**, **Edit**, and
**Controls**. Layers and properties use the full screen width, with a live preview
above them. Preview expands the canvas and reveals the Move, Core, and Snap tools.
In landscape, the preview and active panel sit side by side, including tablets.
Compact sizing is the default: 30-pixel fields, 32-pixel buttons, and inline XYZ
controls keep the interface small. Choose **UI size → Comfortable** at the bottom
of Layers for larger controls; this preference is saved in your browser. Save
status, the plugin guide, and Help are there too. The layout adapts to the
software keyboard and device safe areas, retaining your selection and values
when you rotate the device.

Drag empty space to orbit; pinch with two fingers to zoom and pan. Touch starts in
camera mode. Enable **Move** in the expanded preview to drag a layer or its XYZ
handles. Starting a pinch cancels an unfinished geometry move. In the path editor,
a two-finger gesture navigates without adding vertices. Numeric text grows while
focused for easier entry; typed geometry values retain their precision.
The path editor fills the screen: **Settings** opens exact coordinates, smoothing,
snapping, and selection transforms; **Canvas** returns to drawing. Undo, Redo,
and Apply stay within reach in either orientation. Tap **?** for drawing tips.

## Start quickly

- **Templates:** 24 ready scenes in six groups. Your current scene stays in Undo.
- **Add a shape:** 23 basic shapes, plus drawing, text, pictures, SVG, coordinates and formulas.
- **Write text** and **Picture:** turn a word, logo or silhouette into a point cloud. Pictures
  are read in your browser and never uploaded.
- **Motion presets:** Spin, Flow, Heartbeat, Storm and others set a layer's motion in one press.
- **Search actions (Ctrl+K):** find any command, layer, template or preset by name.

## Send it to players

The **Players** tab decides where the formation goes:

| Mode | Result |
| --- | --- |
| Around your core | One formation at the Gravity core |
| A copy on every player | Parts are shared so each player gets the whole formation |
| One layer per player | The first player gets layer 1, the next layer 2 |
| Visit players in turn | The formation stops at one player, then glides to the next |
| Surround everyone | Centered on the group and widened until everyone is inside |

The preview uses stand-in players; **Preview players** changes how many. In game the shape
follows your selected targets, or everyone when none are selected.

**Scene check** reports the fastest part, spacing, size and parts per player. It warns when a
layer would exceed the default Max Speed of 500 studs/s or when parts sit too close together.

## Create your own geometry

- **Custom paths:** Place vertices or draw a freehand stroke. Edit points in
  the XY, XZ or YZ plane, or enter exact 3D coordinates. Keep a path open, close
  it into an outline, or smooth its segments. Separate paths can be separate layers.
- **Polygons and primitives:** Start with an adjustable regular polygon or a
  basic 3D shape, then use position, rotation and scale to combine layers.
- **SVG and coordinates:** Import vector outlines or a set of XYZ coordinates.
  Imported geometry becomes editable project data. SVG import samples outlines;
  it does not reproduce an SVG's rendered fills, text, images or effects.
- **Formulas:** Sample mathematical curves or surfaces into geometry. Formulas
  are parsed as math, and the resulting points are stored in the project. Apply
  the normal motion controls to animate them.
- **Surfaces from paths:** Extrude a drawn outline into walls or revolve a
  profile around an axis. The result is a new point cloud with editable vertices.
- **Repetition:** Arrange independent copies in a line or around an axis, with
  their own geometry, animation and copied controls.

In the path editor, use **Draw** to connect points and click the first point to
close an outline. Switch to **Move** to drag a vertex, or select its number and
edit X, Y and Z directly. **Insert vertex** adds a midpoint after the selected
point. Crossed edges are supported; combine separate paths to keep independent
outlines or motions. Choose **Apply path** when the drawing is ready.

Use **Select** to tap several vertices or drag a selection box. On desktop,
Shift-click also toggles selection. **All**, **None** and **Invert** help select
detailed paths and point clouds. In **Move**, dragging a selected point moves
the whole selection. Arrow keys nudge the group; Shift increases the step.

Expand **Transform selection** for exact XYZ movement, rotation and scaling.
Scaling and rotation use the selected points' center, followed by movement.
Negative scale mirrors the selection; zero flattens it. **Set selected to
coordinate** aligns points to an exact plane. The single-vertex coordinate
fields still edit the active point. These edits support undo/redo and stay in
the draft until **Apply path**.

Select a path layer and choose **Make a surface** in Properties:

- **Extrude outline walls:** Choose an axis or a custom direction and set depth.
  Center the depth on the path if desired. Open paths make ribbons; closed paths
  make hollow walls without end caps. Negative depth reverses the direction.
- **Revolve profile:** Choose X, Y or Z, a pivot, a starting angle and a sweep.
  Partial sweeps leave an opening; a full turn joins around the axis without
  duplicating the final row. A profile extending away from the axis produces a
  surface; a straight profile on the axis cannot.

Samples along the path × surface rows must stay at or below 4,096. The result
retains the source's position, rotation, scale and color, using control defaults,
and starts without motion. Add animation to the new layer as needed. The source
path remains available for creating other variations. Generated vertices are
stored in the project; subsequent source edits do not change existing surfaces.

Select any layer and choose **Repeat / arrange** beneath the layer utilities.
**Copies to add** excludes the original. Linear copies use successive XYZ
position and rotation steps. Radial copies rotate around a world axis through a
pivot; the pivot can be entered in world space or in the source layer's local
coordinates. Full turns space the original and copies evenly; partial sweeps
include the final angle. Clear **Rotate each copy with the arrangement** to keep
their original orientation. Copied sliders, switches and buttons target their
own new layers and retain their names. Transform defaults follow each copy;
slider ranges expand when necessary. The whole arrangement is one undoable edit
and must fit the project's 64-layer and 96-control limits.

Formula parameters `u` and `v` range from 0 to 1; angles use radians. For example,
`X = 60 * (u - 0.5)`, `Y = 15 * sin(tau * u)`, `Z = 0` creates a wave-shaped
curve. For a surface, use `Z = 40 * (v - 0.5)`. A curve or surface can contain up
to 4,096 sampled points, and each expression accepts up to 500 characters.

## Animate your formation

Preview the result as debris, then adjust each layer's spin, orbit, bob, pulse,
waves, twist, taper and scatter. **Part movement** adds flow along an outline and
independent XYZ movement for its pieces. Bind numeric properties to sliders, add
visibility or fill switches, or use action buttons to restart, reverse and reset
a layer. Controls work in the preview and exported plugin. Undo and redo work
across project edits.

Drawing, importing or generating geometry does not enable motion automatically.
If the clock advances while a custom path or surface stays still, select its
layer and open **Part movement**, or choose **Configure movement** when the
preview says **No movement configured**. Set **Path flow speed** above zero on
an outline, or set an **X**, **Y** or **Z distance** above zero with a nonzero
**Movement frequency**. Spin, bob and the other motion sections are also
available. Under **Spin & timing**, keep **Time scale** nonzero; zero freezes
that layer, and **Layer clocks frozen** means the layers with configured motion
have stopped clocks. Press **Play** to advance the preview clock.

**Path flow speed** is available on custom paths, polygons, rings and lines.
Closed paths, polygons and full rings circulate continuously. Open paths,
lines and partial rings travel back and forth at their ends. Negative speed
reverses the flow. Speed measures distance along the local centerline in studs
per second, before deformation and layer scaling; tube offsets and transforms
can change a piece's speed in world space. Smooth paths follow their sampled
curve. Flowing tubes stay continuous at corners, but their cross-sections can
narrow at sharp bends or reversals.

Every layer type, including generated surfaces and imported point clouds,
supports local XYZ oscillation. Each **distance** is the center-to-peak
displacement along that local axis. **Movement frequency** sets cycles per
second; zero holds the offsets still. **Stagger across parts** spreads the
motion over the pieces: 0 moves them together, and 1 spreads one complete cycle
across the layer. Expand **Axis phases** to set the starting phase and separate
Y/Z phase offsets. For example, equal X/Y distances with a 90° Y phase offset
make each piece orbit its own position. These offsets follow the layer's scale,
pulse and rotation, and can combine with path flow or whole-layer motion.

Flow and XYZ motion use the same layer clock as spin, orbit, bob, pulse and
waves. **Time scale**, **Time offset** and restart/reverse/reset control actions
therefore affect them together. Their numeric settings can be bound to sliders,
saved in project JSON and exported to Lua.

Use **Track a part** to show an amber marker on one sampled piece in the selected
layer. It makes circulation visible when an evenly filled outline appears
unchanged. The tracker is a preview overlay; its marker is omitted from saved
geometry and exported Lua.

## Save and export

Save a JSON project to keep an editable, portable copy. Browser autosave is local
to the browser and site origin and depends on available storage. Large projects
can exceed the browser's quota; the editor will tell you to save JSON instead.
Choose **Export → Copy Lua**, then open the in-game shape selector and choose
**+ Custom shape**. Paste the full Lua script, name your formation, and choose
**Review shape**, then **Add & use**. The review shows its controls and whether it
can be saved locally. Closing the editor retains an unfinished draft. Its controls appear immediately on desktop or mobile. The game
saves it in `GravityShapes` when your executor supports file storage; otherwise
the editor reports that it is available for this session only. You can also
download a `.lua` plugin, put it in `GravityShapes`, and restart Project Gravity
to select it by filename.

To add a downloaded file immediately, choose **Local file** in the in-game editor
and enter its path in your executor's workspace, then **Review shape** and
**Add & use**. This avoids the text box's size limits. Review runs initialization
once and Add reuses that module. A new matching file in `GravityShapes` is
registered without rewriting it.

If you edit the scene while a project file is loading, the builder keeps those
edits and asks you to select the file again. Selecting another file supersedes
the earlier read. Closing an SVG/coordinate import or editing its source also
cancels pending file results.

Projects support up to 64 layers, 4,096 vertices per path and 8,192 preview parts.
New scenes start with **128 debris parts**. Existing projects retain their saved
count. Adjust **Preview settings → Debris count** to see your formation at other
densities. Vertex samples describe the geometry; the debris count controls how
many parts are distributed across it.
Project JSON imports allow up to **64 MiB**, including files saved with every
layer at its geometry limit. SVG and coordinate source imports retain a separate
**2 MB** limit. Saved projects contain the resulting geometry and do not need
the original source files to reopen.
Imported and generated coordinates must be between −5,000 and 5,000 studs.
Very detailed outlines need enough debris to remain legible. The preview samples
target positions in studs relative to the Gravity core, with
Y up. Match the debris count, shape controls, and animation time when comparing
it to the game. Browser and exported Lua use the same sample allocation, local
geometry, deformation, rotation and world offsets. Animated exports request the
system's per-frame tracking; static exports retain normal scheduling. Live Roblox
physics, collisions, speed limits, network ownership and available parts still
determine how closely the real debris follows those targets. Numeric geometry
properties preserve full precision; Roblox slider controls support up to six
decimal places. The playback clock follows elapsed time even on slower devices.

## Run locally

From the repository root:

```powershell
python tools/serve_site.py
```

Open **http://127.0.0.1:8000/** for the homepage,
**http://127.0.0.1:8000/builder/** for the editor, and
**http://127.0.0.1:8000/guide/** for the plugin guide. Serve the repository
root over HTTP so navigation and JavaScript modules resolve together.

For Cloudflare Pages Git integration, use framework **None**, build command
**`exit 0`**, build output directory **`.`**, and leave the root directory unset.
The hosted URLs use the same paths as the local server. See the
[hosting instructions](../docs/PLUGINS.md#publish-the-website).

## Folder map

| File or folder | Responsibility |
| --- | --- |
| `index.html`, `style.css` | Page structure and the shared editor layout |
| `mobile-layout.mjs`, `mobile.css` | Responsive workspace navigation, touch targets, safe areas and keyboard layout |
| `editors/path-editor-mobile.css` | Full-screen touch drawing with separate canvas and settings views |
| `app.mjs` | Project state, layers, property controls, undo/redo and saving |
| `project-file.mjs` | Portable JSON serialization and project file size validation |
| `model.mjs` | Project validation and formation sampling |
| `crowd.mjs` | Player targeting modes and preview players |
| `templates.mjs`, `motion-presets.mjs` | Ready scenes and one-press motion |
| `analysis.mjs` | Speed, spacing and size for Scene check |
| `command-palette.mjs`, `thumbnail.mjs` | Action search and library pictures |
| `geometry/raster.mjs` | Text and pictures to points |
| `viewport.mjs` | Canvas 3D preview, camera, scene interaction and part tracking overlay |
| `exporter.mjs` | Standalone Project Gravity Lua generation |
| `geometry/path.mjs` | Custom path geometry and sampling |
| `geometry/flow.mjs` | Centerline flow, open/closed travel and continuous tube sampling |
| `geometry/formula.mjs` | Math expression parsing and curve/surface sampling |
| `geometry/vertices.mjs` | Precise, bounded selection transforms and flattening |
| `geometry/surface.mjs` | Extruded and revolved path surfaces |
| `geometry/arrangement.mjs` | Independent linear/radial copies with remapped controls |
| `importers/geometry.mjs` | SVG and XYZ coordinate imports |
| `editors/path-editor.mjs`, `editors/path-editor.css` | Interactive path drawing and vertex editing |
| `editors/source-editor.mjs`, `editors/source-editor.css` | Import and formula dialogs |
| `editors/surface-editor.mjs`, `editors/surface-editor.css` | Surface settings and preview |
| `editors/repeat-editor.mjs`, `editors/repeat-editor.css` | Repetition settings and preview |

Browser modules use relative imports. Keep the folder structure when copying or
hosting the builder. Tests remain in the repository's `tests/` folder; see the
[repository README](../README.md#web-formation-builder) for the optional
Playwright setup. Playwright is a development test tool, not an editor dependency.

Run the geometry, model and control checks from the repository root:

```powershell
node tests/web/builder_model.test.mjs
node tests/web/builder_creation.test.mjs
node tests/web/builder_project.test.mjs
node tests/web/builder_controls.test.mjs
node tests/web/builder_vertices.test.mjs
node tests/web/builder_surface.test.mjs
node tests/web/builder_arrangement.test.mjs
node tests/web/builder_motion.test.mjs
node tests/web/builder_players.test.mjs
node tests/web/builder_touch.test.mjs
node tests/web/builder_runtime.test.mjs
```

With the optional Playwright setup, run the browser checks:

```powershell
node tests/web/builder_browser.cjs
node tests/web/builder_mobile_browser.cjs
node tests/web/builder_touch_browser.cjs
node tests/web/builder_clock_browser.cjs
node tests/web/builder_path_browser.cjs
node tests/web/builder_import_browser.cjs
node tests/web/builder_project_browser.cjs
node tests/web/builder_controls_browser.cjs
node tests/web/builder_vertices_browser.cjs
node tests/web/builder_surface_browser.cjs
node tests/web/builder_arrangement_browser.cjs
node tests/web/builder_customization_browser.cjs
node tests/web/builder_tracking_browser.cjs
node tests/web/builder_playback_browser.cjs
```

These cover desktop/mobile navigation, drawing and imports, selection transforms,
surfaces and repeated layers, controls, exports, part tracking and playback, and
reopening large projects even when browser autosave reaches its quota. The
customization suite exercises the combined vertex → surface → repeated-layer
workflow through undo and reopening.

The model, controls and motion suites also compare generated Lua against browser
behavior when Lua, LuaJIT or Luau is available; set `LUAU` or `LUAJIT` to its
executable path if it is not on `PATH`.

The runtime suite uses Lune (`LUNE` or `lune` on `PATH`) to exercise both Roblox
system variants at several frame rates, including native Vector3 precision,
moving-core targets, speed limits and static scheduling.
