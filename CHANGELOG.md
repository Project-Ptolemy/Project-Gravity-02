# Changelog

## December 29, 2026 - New panel, closer tracking and saved setups

- Redesign the panel. One window with a sidebar replaces the main strip and its five side windows, and a shape's settings sit beside the shape list. Desktop and mobile now share one `UI.lua`.
- Keep parts on moving targets instead of trailing them. In the new `tools/bench_physics.lua` the typical distance from target falls from 1.2 to 0.2 studs at 60 FPS, and from 2.4 to 0.6 at 30 FPS.
- Save a shape with its settings as a named setup, share it as a code, or put one shape back to its defaults.
- Retry failed downloads, load each shape once, and say why a shape could not be loaded.
- Ask before Reset All Settings and before deleting a setup.
- Rename the mobile buttons to whole words: Place, Clear, Up, Down, Pause and Off.

## December 27, 2026 - Map-wide shapes and giant animals

- Add 17 server-wide shapes that cover the map instead of following players. Nine are giant animals: Koi Heaven, Sky Whale, Dragon Dance, Peacock Throne, World Turtle, Nine-Tailed Fox, Spirit Stag, Crane Flight and Monarch Migration. The others are Heaven's Mandala, Falling Galaxy, Living Tide, Skyline Weave, Eternal Sakura, Mirror City, Moonfall and Skyfall Cascade.
- Scan the map for its size, streets and rooftops while one of them is active, so formations flow over buildings and notice when they fall. Plugins can read the scan with `M.MapWide`.
- Raise the formation preview's Ghost Count limit from 200 to 1,000. Markers are added over a few frames and grow with the formation, so map-sized shapes can be seen.

## December 27, 2026 - Server-wide shapes, categories and a rebuilt website

- Add 14 server-wide shapes that reach every player, or only the ones you target: Coronation, Crossfire, Grand Colosseum, Hive Mind, Judgement Pillars, Living Planets, Meteor Census, Roll Call, Serpent of Souls, Server Eclipse, Server Siege, Soul Chain, Thousand Hands and Twister Outbreak.
- File all 131 shapes in ten categories. The desktop and mobile shape selectors get category tabs, and Keybinds and Part Control use the same groups.
- Add Shuffle, Auto Cycle and Spare Friends. The status HUD shows how many players a server-wide shape is reaching.
- Widen the desktop shape selector and shrink the mobile selector's buttons so more shapes fit.
- Rebuild the web shape builder: ten new basic shapes, 24 templates, motion presets, text and picture tracing, player targeting, a scene check, a timeline and a command search.
- Tesseract spreads its parts along all 32 edges instead of stacking them on 32 points, and Möbius Strip fills its surface evenly.
- Add a shape gallery with a GIF of every shape, and a new homepage with a live formation.
- Replace the bright green website palette with muted slate and blue.
- Move the website to `builder/`, `gallery/` and `guide/`, images to `docs/media/` and website tests to `tests/web/`. Old page addresses redirect. The plain text prompt is now at `guide/plugin-prompt.txt`.
- Add `tools/preview_ui.py`, which draws the in-game panels in a browser.

## December 27, 2026 - Panel cleanup, ownership easing and shared engine

- Ease parts in over one second when their ownership is handed over, so large handovers no longer arrive at full speed.
- Number only the driven parts of welded assemblies, so they leave no gaps in a formation. Pieces that break off join at the end of the order.
- Show parts owned by others, welded pieces and waiting parts on a second HUD line. Restyle the HUD as a compact panel that fits its text, with colour only on the state.
- Show a thin scrollbar on the long panels.
- Tidy the panels: settings fold under section headings, the tool buttons share a small grid, descriptions are one short line or gone, and colour is kept for state and launch buttons.
- Say what a failing shape returned and for which part.
- Use one `System.lua` for desktop and mobile. Touch core dragging now also works on touchscreen desktops.
- Let testers load another branch with `_GRAVITY_BRANCH`.
- Load files from the Project-Ptolemy repository directly instead of through the old CarlDV address.
- Run the offline suites on every push and pull request, and add `tools/run_suites.mjs` to run them locally in parallel. Repair `session_lifecycle` under Lune.

## December 27, 2026 - Part collection and ownership handling

- Keep watching parts that were anchored, outside the claim radius or over the part ceiling, and claim them once that changes. Previously each part was tested only once, so maps that unanchor their buildings later were missed.
- Switch a part's actuators off while another client simulates it, so an old command no longer fires when ownership arrives.
- Drive welded assemblies through their root part instead of pulling every welded piece toward a different slot.
- Release parts with corrupted positions and recover from an invalid core position instead of reporting a shape error. Keep Killer's animation phase finite.
- Refresh the local simulation radius every frame.

## November 26, 2026 - Motion tracking and whole-vehicle collection

- Use each held part's actual update interval for smoothing, angular damping, positional error integration, and target velocity. Bound closing speed between scheduled updates and track jumps at the character's actual height.
- Support server-registered, unanchored vehicle models as single formation slots on desktop and mobile. Scale lift by rigid assembly mass and release the whole model when a seat becomes occupied or its topology changes.

## October 25, 2026 - Custom imports and physics reliability

- Completely remove the legacy `ai/` implementation, `ai_chat.lua`, its obsolete tests and tooling references.
- Add Local file imports for large custom shapes, retain drafts across input modes, reuse reviewed modules, verify saved bytes and register existing matching files without rewriting them.
- Validate saved and downloaded modules, initialize saved plugins once, support read-only discovery and recover from malformed saved settings. Correct ten slider/toggle defaults across five shipped shapes.
- Isolate shape callback failures, reject nonfinite vectors, enforce speed limits after all held-part corrections, clear stale tracking on pause/re-enable and serialize yielding physics sweeps on desktop and mobile.
- Preserve browser edits and newer file selections when asynchronous imports finish late.
- Expand import, loader, catalog, physics and browser regression coverage; repair mutation-runner isolation and standalone Luau test support.

## September 29, 2026 - 42 new moving formations

- Add Tsunami's twin curling breakers and Killer's rapid converging rubble volleys from the recommendations sketches.
- Add Cataclysm Dragon, Thunderbird, Abyssal Maw, Dreadnought, Titan Stampede, Rift Reaper, Extinction Comet, Faultline, Eruption and Oblivion Drill.
- Give each formation seven controls, large defaults, active travel, deterministic debris slots, reversible animation and isolated cleanup. Register all twelve for desktop and mobile.
- Use frame tracking and a speed-budgeted animation clock for Killer's fast passes.
- Add thirty more distinct vast formations: branching networks, crossing highways, folding grids, rolling machinery, moving fortifications, tectonic plates and broad disaster fields. Each has five to seven controls; the full set is documented in docs/VAST.md.
- Add mixed-debris previews, sparse galleries and geometry/runtime regression checks. Update the preview catalog for all 117 active shapes and four review modules.

## September 28, 2026 - Effects and physics controls

- Raise Goro Goro no Mi's Flicker Rate slider and runtime limit from 60 to 300.
- Animate Storm Gyre lightning with bounded crackle waves, and keep Alien Mothership's tractor beam attached to its hull without full-length target wraps.
- Change Black Hole v2's core to crossing, tilted orbits inspired by Dense Spin. Cache shared rotation and remove forced per-piece angular spin.
- Make held Black Hole debris follow Preserve Collisions independently of Explosion Noclip. Preservation and disabled physics restore original collision values consistently on desktop and mobile.
- Keep Damping active with Force Smooth, Max Fidelity and frame tracking. Use stable correction damping across the 0?5 range while preserving intended target motion.
- Add desktop/mobile runtime regressions for damping, collision policy, core motion, lightning and beam continuity at multiple frame rates and update strides.

## September 23, 2026 - Black Hole v2 motion

- Replace the spiral-to-core position blend with a continuous inward orbit that tightens into a filled sphere without reversing direction or crossing through the center.
- Spin the settled sphere about a fixed upright axis at 720 degrees per second by default. Ease radius and inlet tilt changes, preserve capture progress during speed changes, and keep an optional accretion ring.
- Add opt-in frame tracking on desktop and mobile so fast orbits hold their geometry through velocity constraints while respecting speed limits. Cache the settled core's shared rotation for large part counts.
- Verify spherical volume, capture continuity, release/regrab behavior and actual commanded motion at 30, 60 and 144 Hz in offline fixtures.

## September 23, 2026 — Project UAI controls

- Connect both desktop and mobile PROJECT UAI buttons to the current Gravity context, enabling native engine, shape, targeting, and plugin tools in UAI 1.6.0.
- Publish `_GRAVITY_CONTEXT` after successful initialization so UAI can discover an already-running Gravity session. Unload clears only that session's own handle; reloads expose the new context.
- Complete native desktop/mobile control hooks for Part Control, core and shape keybindings, favorites, interface and visual performance settings, FPS, core color, ignore tags, manual Slingshot actions, and settings reset. Expose a session ID for stable external part references.
- Add mobile shape-switch and keybinding parity, including conflict checks, runtime rebinding, shape shortcuts, and cleanup while retaining existing mobile input action names.
- Share native settings effects and reset behavior through `RuntimeControls.lua`. Reset restores world visuals, frame cap, HUD, scale, hotkeys and late-registered plugin defaults while preserving live settings-table references.
- Refresh Part Control sliders and toggles without replaying callbacks or rebuilding a control during selection changes. Preserve native collision priorities for free physics, shape requests and ride mode when changing collision settings.
- Guard external part assignments after shape-loading yields. Release All also clears unselected ride/physics overrides without a pin/manual/shape mode.
