# Project Gravity.

Project Gravity is a Roblox script that grabs unanchored parts and moves them around you in different shapes using physics constraints

## Features
- Grabs unanchored parts automatically
- Has 148 shapes in ten categories, each with its own [GIF in the gallery](gallery/index.html)
- 31 server-wide shapes: 14 that reach every player, or only the ones you target, and 17 that cover the whole map
- Shuffle, or let Auto Cycle change shape inside the open category
- Works on both Desktop and Mobile
- Lets you tweak speed, damping, and other physics live
- Formation controls: slow down or reverse the shape's clock, mix two
  shapes together, preview a formation with up to 1,000 markers before grabbing anything, sort which part
  gets which slot, cap how many parts are held, and filter what may be claimed by size, name,
  tag or distance
- Keeps parts on moving targets instead of trailing behind them
- Saves your settings automatically
- Save a shape with its settings as a named setup, or share it as a code
- Shape plugins support real action buttons and circular mobile steering
- Add custom shapes in game: paste Lua or open a local file, review it, and use it immediately
- The UI's **X** fully unloads the session, including the core, constraints and keybinds

### Server-wide shapes

Fourteen shapes are built around the players: **Coronation, Crossfire, Grand
Colosseum, Hive Mind, Judgement Pillars, Living Planets, Meteor Census, Roll Call,
Serpent of Souls, Server Eclipse, Server Siege, Soul Chain, Thousand Hands** and
**Twister Outbreak**. With targets selected they follow only those players. **Spare
Friends** leaves your friends out, and the status HUD shows how many players are reached.

Seventeen more are laid over the map itself. They find its rooftops and streets, span all of
it and flow over the buildings. Nine are giant animals: **Koi Heaven, Sky Whale, Dragon Dance,
Peacock Throne, World Turtle, Nine-Tailed Fox, Spirit Stag, Crane Flight** and **Monarch
Migration**. The rest are **Heaven's Mandala, Falling Galaxy, Living Tide, Skyline Weave,
Eternal Sakura, Mirror City, Moonfall** and **Skyfall Cascade**.

**[See what each one does](docs/SERVER.md).**

### Motion and whole-vehicle pickup

On desktop and mobile, smoothing and angular damping use the elapsed time since
each part's last update. Positional attraction limits closing speed for the time
a command will be held. This helps high pull strengths settle on the target at
low frame rates. Predictive tracking leads horizontal movement and follows the
character's actual jump height.

To enable whole-vehicle pickup in your Roblox experience, install
[VehicleGravity.server.lua](studio/VehicleGravity.server.lua) as a **Script** in
**ServerScriptService**. Add each pickup as a direct **Model** in the
`Workspace.GravityVehicles` folder and set its **PrimaryPart** to the chassis.
The server creates the folder on startup if needed. Every vehicle part must be
unanchored, with its physical connections contained in the model and seats empty.

Start Gravity normally. A nearby vehicle counts as one formation slot alongside
loose debris. The server applies lift at each rigid assembly's center of mass,
so welded panels share chassis lift and articulated wheels retain their joints.
Vehicle collisions, mass, and rotational freedom stay as the place authored them.
The server grants pickup within 160 studs, releases beyond 240, and limits
vehicle translation to 160 studs/s. Disable lets the vehicle fall. Stop or
Unload removes the forces and preserves its momentum.

### Thirty vast formations

Thirty additional shapes focus on enormous structures and fields: **Constellation
Lattice, Event Horizon Array, Parallax Grid, Continental Conveyor, Worldbreaker
Wheel, Guillotine Array, Continental Shelf, Polar Rift**, and more. Each has a
distinct structure and motion, with five to seven controls. Networks flex and
exchange debris, machinery rolls and strikes, and terrain fronts advance.

**[Explore all thirty with motion previews](docs/VAST.md).**

### Twelve moving disasters

**Tsunami** forms twin curling breakers with a moving shoreline. **Killer** drives
fast staggered debris volleys through the core and curves them back for another pass.
Both are based on [these drawings](docs/media/sketches/).

Ten more large shapes join them: **Cataclysm Dragon, Thunderbird, Abyssal Maw,
Dreadnought, Titan Stampede, Rift Reaper, Extinction Comet, Faultline, Eruption,
and Oblivion Drill**. They charge, dive, bite, break and sweep through broad paths,
with seven simple controls each. Select them by name on desktop or mobile.

**[Watch all twelve move and see the controls](docs/DISASTERS.md).**

### Shape and plugin update

**Black Hole v2** draws parts through a tightening spiral into a densely filled sphere.
The spiral flows into fast, crossing 3D orbits inspired by Dense Spin. The core
stays densely filled while each piece travels through changing heights.
**Pull In Speed** controls how quickly parts arrive; **Spiral Speed** controls the
incoming swirl. **Ball Spin Speed (deg/s)** defaults to 720 (two turns per second),
with a maximum of 1,440. Large cores respect the global Max Speed limit.
**Ball Radius** resizes the sphere smoothly; zero pulls everything to the center.
The optional **Accretion Ring %** starts at zero so every part joins the sphere.
Use its **Regrab All Parts**, **Stop Grabbing** and **Explode** buttons to recapture,
release or launch debris. Released parts follow normal gravity and keep their momentum. Held parts follow
**Preserve Collisions**; **Explosion Noclip** only affects the explosion. Preserving
collisions always restores each part's original collision setting.

**Storm Gyre** lightning crackles along its branches, and **Alien Mothership**
keeps its flowing tractor beam attached to the underside of the ship. **Damping**
now controls settling even with Force Smooth or Max Fidelity enabled, without
slowing the formation's intended motion.

**Phoenix Ascendant** now bends through turns from head to tail, with wingbeats
traveling through the feathers. **Megalodon** follows a banked 3D patrol with swoops
and a trailing body. Archived **Drop** smoothly gathers a canopy before releasing
a staggered wave, with controls for timing, scatter and momentum.

On touch devices, **Broom**, **Twin Core Beam**, **Goro** and **Raigo** have a circular
steering stick and a separate action button. One finger aims while another acts.

The **[plugin guide](docs/PLUGINS.md)** covers the module API, Buttons, mobile input,
release physics and cleanup. The **[web plugin guide](guide/index.html)**
includes **Copy full LLM prompt**; the [plain text prompt](guide/plugin-prompt.txt)
can also be pasted into Project UAI or another AI.

**[Updated creature paths](docs/media/updates/creatures-motion.gif)** ·
**[Black Hole v2 and Drop preview](docs/media/updates/release-motion.gif)**

### New formations

**[Watch every shape move: 13 GIFs, six shapes per GIF](docs/media/motion/index.md).**
This gallery is a snapshot of the earlier 74 active shapes plus four review modules,
with scripted inputs labeled for interactive tools. It predates Black Hole v2 and the
latest Phoenix, Megalodon and Drop changes.

![Six creatures in motion](docs/media/motion/shapes-01.gif)

The 15 additions are **Abyssal Jellyfish, Void Cathedral, Ouroboros, Hopf Fibration,
Celestial Manta, Megalodon, World Tree, Ragnarok Hammer, Eclipse Scythe, Aegis Bastion,
Singularity Trident, Ghost Galleon, Infernal Skull, Chrono Hourglass, and Storm Gyre**.
Find them by name in the desktop or mobile shape selector.

They use compact silhouettes, deterministic part placement, and broad structural
features for Natural Disaster Survival's mixed bricks, beams and wall panels.
**Debris Scale %** starts at 55; reduce it when there is less rubble to fill the shape.
The formation keeps a small shared orbit even when its pattern speed or Formation
Time Scale is zero. The six earlier showcase formations and the improved Torus Knot,
Klein Bottle and Möbius Strip also use this continuous motion.

**[Formation guide, images and math improvements](docs/FORMATIONS.md)** includes the
dense and sparse debris galleries, controls, and the details of Phoenix banking,
complete stacked Rift mouths, even-speed torus links, and continuous surface seams.
The previews show actual module trajectories in a synthetic debris fixture; live
Roblox physics and network ownership still depend on the game session.

## Web shape builder

Start at the [main homepage](index.html), then open the
[web shape builder](builder/) or the separate
[plugin guide](guide/). Draw custom paths
and freehand strokes, edit vertices in 3D, build regular polygons, and combine
independent layers. Import SVG outlines or 3D coordinates, or generate curves and
surfaces with formulas. Move, rotate or scale selected groups of vertices, extrude
or revolve your drawn profiles, and repeat layers in lines or radial arrangements.
Add transforms, motion and in-game controls, then save an
editable JSON project or export a Lua module for Project Gravity.

Start from 24 templates or 23 basic shapes, type a word, or trace a picture. The
**Players** tab puts a copy on every player, gives each player a different layer, visits
players in turn, or surrounds everyone. **Scene check** warns when parts would have to
move faster than Max Speed. Press **Ctrl+K** to search every action.

Under **Part movement**, send pieces along paths, polygons, rings and lines, or
give every layer individual XYZ motion with stagger and axis phases. **Track a
part** highlights one piece in the preview so circulation is easy to see. New
custom geometry starts without motion: if the clock advances but the pieces
stay still, use **Configure movement** and set a nonzero flow speed or movement
distance/frequency. The layer's **Time scale** must also be nonzero.

New scenes default to **128 debris parts**. Existing projects keep their saved
count; change it under **Preview settings → Debris count**.

The editor uses vanilla JavaScript, HTML and CSS, with no framework, external
runtime packages or build step. Projects autosave when browser storage has room;
download JSON to keep a portable copy. Project imports allow up to 64 MiB, enough
for the full geometry limits. See the [builder guide and folder map](builder/README.md)
for drawing, imports, formulas and practical limits.

From the repository root, serve the entire website without installing any packages:

```powershell
python tools/serve_site.py
```

Open **http://127.0.0.1:8000/** for the homepage,
**http://127.0.0.1:8000/builder/** for the editor, or
**http://127.0.0.1:8000/guide/** for the plugin guide.

For Cloudflare Pages connected to this Git repository, choose **None** as the
framework, **`exit 0`** as the build command, and **`.`** as the build output
directory. Leave the root directory unset (the repository root). The entry page
is `/index.html`, with the builder at `/builder/`, the gallery at `/gallery/` and the
guide at `/guide/`. The old `/docs/plugins/` addresses redirect.
See [hosting details](docs/PLUGINS.md#publish-the-website).

Use **Export → Copy Lua**, then open Project Gravity's in-game shape selector and
choose **+ Custom shape**. Enter a name, paste the complete script, and click
**Review shape** to check the module and inspect its name, controls and storage
information. Choose **Add & use** to import and select it, or **Back** to keep editing.
This works on desktop and mobile, including compatible Lua shape scripts from
other sources. Closing the editor keeps your draft for this session. Existing
shape names cannot be overwritten.

For a downloaded or large script, choose **Local file** in the same editor and
enter its path in your executor's workspace. Review reads the whole file without
putting it in the text box. A new file already in `GravityShapes` can be added
directly without restarting or rewriting it. Review initializes the module once;
**Add & use** reuses that reviewed module. Drafts are retained for both input modes.

Imports appear in the shape list immediately. When your executor supports local
file storage, the script is saved to `GravityShapes/<name>.lua` for future sessions;
otherwise the editor reports that it is available for this session only. You can
also save an exported `.lua` file in `GravityShapes` and restart Project Gravity.
The preview is a geometry editor; Roblox's live
physics, network ownership and available debris affect the in-game result.

**Max Speed** now caps every held-part velocity, including exact-target shapes,
Point Impact and water lift. Per-part speed overrides still take precedence.
Fast formations may need a higher setting to reach their intended motion.
Malformed shape results stop the affected part and show an error while other
parts continue; pause and resume clear stale tracking to avoid sudden jumps.

The optional browser suites run the editor in headless Chromium. Install
Playwright in a separate tools directory, then point the suite at that package:

```powershell
npm install --prefix "$env:TEMP/gravity-browser-tools" playwright
& "$env:TEMP/gravity-browser-tools/node_modules/.bin/playwright.cmd" install chromium
$env:PLAYWRIGHT_MODULE = "$env:TEMP/gravity-browser-tools/node_modules/playwright"
node tests/web/builder_browser.cjs
node tests/web/builder_tracking_browser.cjs
node tests/web/builder_playback_browser.cjs
```

These suites serve the site automatically. Set `PLAYWRIGHT_CHROMIUM_EXECUTABLE` to
use an existing Chromium executable, or `BUILDER_SCREENSHOT_DIR` to save desktop
and mobile review images.

## Usage
Just run `main.lua` in your executor. It pulls the rest of the files directly from GitHub

### Beta branch
To test changes before they reach everyone, run:

```lua
getgenv()._GRAVITY_BRANCH = "beta"
loadstring(game:HttpGet("https://raw.githubusercontent.com/Project-Ptolemy/Project-Gravity-02/beta/main.lua"))()
```

Both lines are needed: the first makes the loader fetch every other file from beta too.
It applies to that run only. Running `main.lua` as usual returns to the stable version.

The **PROJECT UAI** button launches [Project UAI](https://github.com/Project-Ptolemy/ProjectUAI) on demand.
With UAI 1.6.0, the desktop and mobile buttons also connect the live Gravity engine.
UAI can inspect and switch shapes, change native controls, target players, invoke
shape buttons, and save or reload custom modules. Long pasted scripts can be used
by their saved file path. The loader exposes `_GRAVITY_CONTEXT` while the session
is running and clears it on unload; UAI follows the current session after a reload.

UAI can also inspect and select held parts by session-scoped IDs, pin or move
groups, assign per-part shapes, change ride/physics overrides, and release them.
Native keybindings, shape shortcuts, favorites, interface and visual performance
settings, frame cap, core color, ignore tags, manual Slingshot controls and settings
reset are available on both desktop and mobile. Key conflicts are rejected; part
assignments recheck the session and selection after a shape download. Reload both
projects to use the complete controls.

### Controls
- **E**: Start script (grabs parts)
- **Q**: Stop/reset (drops parts and removes the core; press E to restart)
- **UI X**: Fully unload (removes the UI, core, constraints and keybinds)
- **P**: Pause parts
- **L**: Disable constraints entirely
- **Left Click**: Hold the anchor to move the center around with your mouse

## Directory

**The script.** `main.lua` downloads these by path, so they stay where they are.

| Path | What it holds |
| --- | --- |
| `main.lua` | The loader |
| `System.lua`, `ShapePhysics.lua`, `VehicleSlots.lua` | Physics and claiming, on desktop and mobile |
| `System_partctl.lua`, `System_sculptor.lua` | Part Control and Sculptor |
| `UI.lua`, `UI_elements.lua` | The panel, on desktop and mobile |
| `Setups.lua` | Saved setups and share codes |
| `mobilever/` | Touch versions of Part Control and Sculptor |
| `MobileControls.lua`, `PluginControls.lua`, `RuntimeControls.lua` | Touch steering, shape controls and settings |
| `CustomShapes.lua`, `CustomShapeEditor.lua` | Importing shapes in game |
| `config.lua`, `math/` | Defaults and settings storage |
| `ShapeCategories.lua` | The category of every shape, used by the game and the gallery |
| `shapes/`, `shapes-onreview/` | One file per shape, and four experiments |
| `studio/` | Optional Studio script for your own vehicle models |

**The website**

| Path | What it holds |
| --- | --- |
| `index.html`, `assets/` | Homepage and shared styles |
| `builder/` | Shape builder |
| `gallery/` | Every shape as a GIF, in `gallery/clips/` |
| `guide/` | Plugin guide, starter shape and AI prompt |

**Everything else**

| Path | What it holds |
| --- | --- |
| `docs/` | Written guides, with their images in `docs/media/` |
| `tests/`, `tests/web/` | Script and engine tests, and website tests |
| `tools/` | Test runner, local server, preview and GIF renderers |

After adding or changing a shape, file it in `ShapeCategories.lua` and rebuild the gallery:

```powershell
python tools/render_clips.py "Shape Name"
python tools/build_gallery.py
```

To look at the in-game panels without opening Roblox, run
`python tools/preview_ui.py FOLDER` and open the two pages it writes.
To measure how closely each shape's parts keep up, run
`lune run tools/test_luau.luau tools/bench_physics.lua`.

## Shape validation

With [Lune](https://github.com/lune-org/lune) and Node installed, run every offline
suite in parallel, or pass part of a name to run some of them:

```powershell
node tools/run_suites.mjs
```

GitHub runs the same command on every pull request and on pushes to `main` and `beta`.

Use Python and the standalone [Luau CLI](https://github.com/luau-lang/luau/releases)
to run the suites, including modules using `continue` and Unicode filenames:

```powershell
python tools/test_luau.py --luau PATH_TO_LUAU tests/plugin_actions.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/black_hole_motion.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/physics_controls.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/vehicle_collection.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/storm_mothership_motion.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/mobile_controls.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/session_lifecycle.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/uai_integration.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/custom_shapes.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/custom_shape_editor.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/loader_shapes.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/physics_robustness.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/part_collection.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/insane_shapes_smoke.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/math_curves_smoke.lua
python tools/test_luau.py --luau PATH_TO_LUAU tests/formation_smoke.lua
node tests/web/plugin_docs.test.js
python tools/sync_plugin_docs.py --check
```

These cover geometry, control limits, mixed part sizes, timing, continuously moving
frozen poses, late claims, cleanup, topology and desktop/mobile runtime behavior.

To check web exports through the in-game importer, set `LUAU` or `LUAJIT` to your
runtime's path and run `node tests/web/builder_custom_import.test.mjs`.

The [gallery index](docs/media/motion/index.md) records the historical demonstration
settings and explains the scripted inputs.

Rebuild the updated clips with the standalone Luau CLI and Pillow:

```powershell
python tools/preview_updates.py --luau PATH_TO_LUAU
```

---
JUN 25 : 12:12AM GMT+8 (PHT)
