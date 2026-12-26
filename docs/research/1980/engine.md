# Godot, world and production

[Back to the plan](README.md) · [Measured results](measurements.md)

<a id="study-07"></a>

## 07 · Keep Crossroads responsible for assembling the game

**First, make the field hands and watch usable without loading the entire map.** This gives movement, character and equipment work a shared test surface before another model is commissioned. Keep the current scene paths, save format and input behavior through that change. The recommendations target this checkout’s Godot 4.7.2 Windows Compatibility build. The linked Godot stable manuals track the current release. Verify lifecycle and export behavior on the pinned executable.

### Where the responsibilities sit

`project.godot` declares no autoloads. `scripts/levels/ashfall_startup.gd` hands the selected profile path to the scene tree and switches to `scenes/levels/crossroads.tscn`. Keep the expedition and its references local to that scene. An autoload survives scene changes, so a global inventory would need extra safeguards to prevent a review session from retaining campaign state. [Godot on autoload lifetime](https://docs.godotengine.org/en/stable/tutorials/best_practices/autoloads_versus_regular_nodes.html)

`scripts/levels/crossroads_scene.gd` builds the world and controls the loading screen. Its `construction_ready` metadata is set before `_finish_loading()` waits for `FieldExpedition.ready_for_play`. The later `play_ready` flag means rendering and controls have resumed. Preserve this distinction. Godot calls child `_ready()` methods before the parent’s, and this project also defers expedition installation. [Godot node callback order](https://docs.godotengine.org/en/stable/classes/class_node.html)

`scripts/levels/crossroads_expedition.gd` spans 3,303 lines in the inspected checkout. It builds UI, checks interaction rays, ticks cooking and threats, coordinates extraction and selects held items. No performance gain is assumed from splitting it. Preserve the existing divisions of responsibility. `crossroads_expedition_state.gd` owns run stock and mass. `crossroads_pack_grid.gd` owns temporary placement. `scripts/ui/crossroads_pack_grid_view.gd` reports selection and feedback.

### Three small changes in order

1. **Disconnect the watch from the map hierarchy.** Both `scripts/player/field_watch.gd` and `scripts/player/crossroads_arms.gd` reach up to `../../../FieldExpedition`. Let the level supply the current minute, reduced-motion preference and whether field controls are available. Default to unavailable until initialization succeeds. Keep the sky as the sole clock and the existing sprint, collision and camera checks local. This adds explicit wiring while allowing another parent to exercise the same nodes. [Godot scene organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html)

2. **Consolidate the player shell.** Compare the inline `Player` with `dev/shared/player.tscn` used by Movement and Equipment. Promote their common capsule, head, camera and light to one runtime scene outside `dev/` and the excluded `scenes/player/` tree. Preserve `Player/Head/Arms` and `Player/Head/FieldWatch` in Crossroads. Keep the controller’s per-instance capsule duplication so crouching one actor cannot resize another. Loaded resources can share a cached reference. [Godot resource caching](https://docs.godotengine.org/en/stable/classes/class_resource.html)

3. **Extract one inventory panel.** Move filter, selection and layout work out of `_render_panel()`. Let the panel emit transfer requests containing item IDs and quantities. The expedition checks the current source, eligibility and capacity before changing the ledger. Preserve text-entry focus and consume grid rotation before gameplay handles the same R key. [Godot input dispatch](https://docs.godotengine.org/en/stable/tutorials/inputs/inputevent.html)

### Protect recovery and prove the change

Keep `crossroads_progress.gd` as the sole durable writer. Preserve its two checked version-2 snapshots, stale-writer rejection and interrupted-run abandonment. Keep `profile.begin_run()` before stock generation and successful `profile.settle()` before `ledger.extract()`. Retain item IDs when changing display names or models for the 1980 Ukrainian SSR setting.

For the first experiment, attach the live arms and watch to an isolated instance of `dev/shared/player.tscn`. Supply two fixed times. Compare with `tests/smoke_field_kit.gd` in Crossroads. Freeze the sky cycle, set `sky_hour` to 9.25, hold T and change it to 12.5. Expect 09:15 then 12:30 in both runs. Open the field pack while holding T. A raised wrist, lit dial or changed inventory fails the experiment.

Run `tests/smoke_intro_menu.gd` and `tests/smoke_crossroads_progress.gd` against isolated profiles. Check the Windows PCK in an isolated folder with `tools/check_release_pack.gd`. The all-resources preset relies on exclusions. Reject a package containing labs or the full-body rig, or missing the field grips. [Godot export filters](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html)

<a id="study-08"></a>

## 08 · Measure Crossroads before changing renderers

**Keep Compatibility as the Windows baseline.** Time a repeatable walk with the existing arms, watch and pack before adding more character detail. `docs/performance/PERFORMANCE_MASTER_PLAN.md` still has P01 open. The first attempt in `docs/performance/P01_INITIAL_ATTEMPT.md` exited without a timing file. At `450bafd` one uncapped 1080p South Road traversal took 98.85 seconds, with 13.34 ms p95, 13.97 ms p99 and a 35.04 ms peak. The later 5.24 ms p95 woodland result started at a placed checkpoint. Neither establishes a budget for the current build or a cause for the reported stutter.

### Fix the comparison first

`scripts/levels/crossroads_scene.gd` starts at 05:00 and runs a day in 24 minutes. A one-minute arrival sweep can move from predawn to sunrise, changing light intensity and shadow direction. For **controlled tests only**, follow `tests/capture_production_assets.gd` and set `sky_cycle_minutes` to zero and `sky_hour` to 5 before settling. Record both settings, bump `benchmark_protocol` in `tests/profile_crossroads_walk.gd` and match them in `tools/performance/compare.py`. Keep a separate live dawn crossing to catch transition hitches.

1. Run each clean revision in the foreground on the same Windows machine with matching driver, power plan, Godot 4.7.2 executable and settings. Record one cold launch separately with `-Runs 1`, then capture three warm runs. Use unique receipt names. Verify actual resolution, renderer and audio in each JSON and require the PASS marker.
2. Run `& tools/Measure-CrossroadsWalk.ps1 -GodotExe $env:GODOT_EXE -ReceiptName before -Runs 3 -Resolution 1920x1080 -SweepSeconds 60 -Grass 1.0 -Msaa 2 -NormalAudio`. Repeat as `after`. The sweep turns at the New Game spawn with the flashlight on. The two 10 m walks are short diagnostics. Compare using `python tools/performance/compare.py receipts/overhaul/before receipts/overhaul/after`.
3. Use `-Guided -Runs 1` separately, pressing F9 at each segment boundary. Record at least 60 seconds each through station doors, road, woodland sprint and turns, creek, pack and kitchen, threat, extraction and return. Note actual actions and light state. The comparator rejects guided and `-WoodlandApproach` sessions. Repeat normal capped play in the exported game.

### Find the expensive work

The recorder measures wall time between `frame_post_draw` callbacks. That includes waits and gives no direct GPU duration. Capture display intervals independently with PresentMon on Windows. Its CPU frame estimates can be less precise with OpenGL and Vulkan. [PresentMon limitations](https://github.com/GameTechDev/PresentMon#analyzing-opengl-and-vulkan-applications)

Use Godot’s Profiler for scripts and physics and Visual Profiler for rendering CPU and GPU work. Draw calls and primitives measure submissions. [Godot 4.7 profiler coverage](https://docs.godotengine.org/en/4.7/tutorials/scripting/debug/debugger_panel.html)

For pack hitches, record first open, reopen and filter changes with identical stock. `scripts/ui/crossroads_pack_grid_view.gd` creates one single-frame SubViewport per distinct visible model. Instrument the root and newly drawn previews with `viewport_set_measure_render_time`. Log `viewport_get_measured_render_time_cpu` and `viewport_get_measured_render_time_gpu` separately, adding `get_frame_setup_time_cpu()` once to the CPU total. Disabled measurements return zero. [RenderingServer timing API](https://docs.godotengine.org/en/4.7/classes/class_renderingserver.html)

At woodland turns, correlate `AshfallGrassCoverage` planning and uploads with spikes. Keep its 16 m chunks while testing. MultiMesh saves submissions but culls the whole batch together. [Godot MultiMesh guidance](https://docs.godotengine.org/en/4.7/tutorials/performance/using_multimesh.html) `assets/shaders/ashfall_grass_coverage.gdshader` and `assets/shaders/woodland/woodland_foliage.gdshader` already use opaque, two-sided geometry. Compare 720p against 1080p separately to investigate pixel cost. Overlapping transparent leaf cards can cost more than opaque geometry. [Godot GPU optimization](https://docs.godotengine.org/en/4.7/tutorials/performance/gpu_optimization.html)

### Decide when to switch

For P02, toggle only `Player/Head/Flashlight.shadow_enabled` in a diagnostic build while keeping the beam lit. Capture the same station doorway and compare GPU shadow time and CPU draw submission. Restore the shadow after isolation. Compatibility can require extra passes for shadowed lights. Forward+ clusters lights and can instance matching opaque meshes. [Godot rendering architecture](https://docs.godotengine.org/en/4.7/engine_details/architecture/internal_rendering_architecture.html)

Test Forward+ if lighting or draw submission still causes repeated budget misses after local fixes. The runner pins Compatibility and the comparator rejects different renderers. Use separate matched captures. Verify actual Vulkan or Direct3D 12 selection because fallback can silently change the renderer. Verify the renderer reported by 4.7.2 against the 4.7 documentation. [Godot renderer support](https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html)

Switch only if reference and lower-end hardware improve beyond run variation while preserving night visibility, door shadows and hand alignment. Proposed 1080p targets are median and p95 ≤16.67 ms, p99 ≤25 ms and zero unexplained warm frames over 50 ms. Retain raw frame intervals. Report maximum, counts above 33.333 and 50 ms, and 1% low FPS calculated as 1,000 divided by the mean of the slowest 1% of intervals in milliseconds. Hold a change for review if the median p95 or p99 across runs worsens by over 10% or the count above 50 ms rises. Complete P03 retests, P04 memory checks across ten genuine returns, P05 site budgets and P06 packaged acceptance.

<a id="study-09"></a>

## 09 · Lighting the road, sky and station together

Keep one shadow-casting directional light. First make cloud cover change the light on the road as it changes the visible sun or moon. Judge the result from the player camera, especially at dawn and through a doorway where the exterior and a dim room share the frame.

### What Crossroads does today

In `scripts/levels/crossroads_scene.gd`, `sky_hour` starts at 05:00 and a day lasts 24 real minutes. Opening an expedition view holds the clock. The field watch reads that same hour in `scripts/player/field_watch.gd`. In `scenes/levels/crossroads.tscn`, `apply_daylight()` drives `VisibleSky`, `OvercastDaylight` and `Atmosphere`. Direct light fades to zero at 06:00 and 18:00. Ambient fill carries the transition. Midnight uses 0.12 direct energy and 0.030 ambient, noon 1.15 and 0.40. These are authored values. The old blackout note describes an earlier build.

The unshaded quad in `assets/shaders/crossroads_visible_sky.gdshader` bypasses fog. The static sky supplies black night radiance, and the environment uses explicit ambient color with reflections disabled. In `assets/shaders/crossroads_night_palette.gdshaderinc`, clouds attenuate the solar disc by up to 48% and the moon by only 10%. Neither changes world lighting. Shader `TIME` also continues through pause and rolls over after 3,600 seconds by default. [Godot 4.7 spatial shader reference](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/spatial_shader.html)

### One controlled weather experiment

Add an optional `overcast` input to `apply_daylight()`, defaulting to zero to reproduce today's sky. Try a smooth transition to one over 30 real seconds. Send that value to `paint_sky()` to blend both `clouds` and the separate night `cloud_mask` toward full cover. Fade stars and discs, mute the warm horizon glow and tint distant fog toward the cloud base. Multiply direct energy by `1 - 0.75 * overcast` after the existing horizon fade. Retain the ambient floor for the first comparison. This models broad weather changes and leaves individual moving cloud shadows for later. For repeatable drift, advance a separate elapsed-seconds uniform under the clock's pause condition, preserving continuity across midnight.

On Windows with Godot 4.7.2 and the Compatibility renderer, keep ordinary fog. The 4.7 feature matrix excludes volumetric fog, SDFGI and VoxelGI. [Godot renderer support](https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html) Additional shadowed local lights can require extra passes with different blending. [Godot rendering architecture](https://docs.godotengine.org/en/4.7/engine_details/architecture/internal_rendering_architecture.html) Constant ambient color fills every face equally, so raising it globally can flatten the station. [Godot environment lighting](https://docs.godotengine.org/en/4.7/tutorials/3d/environment_and_post_processing.html) Preserve the supply and repair checks on the warm, unshadowed 1.65 m `ServiceTaskLamp` in `scripts/architecture/police_station_facility.gd`. If light spills through the wall, shorten its range or move it toward the worktop first.

### In-game acceptance

Keep `tests/smoke_crossroads_sky.gd` and the existing `tests/smoke_anchor_startup.gd` requirement that at least 18 of 27 ground samples brighten by more than 0.08 from startup to noon under default conditions. Add paired real-renderer captures at 00:00, 05:00, 06:00, 12:00 and 18:00 with both cover settings. Lock camera, exposure and cloud phase. Set `sky_cycle_minutes` and `cloud_speed` to zero. Exclude hands, HUD and discs from fixed sky, road and verge patches. For new relative luminance comparisons, linearize sRGB pixels once before `get_luminance()`. [Godot Color reference](https://docs.godotengine.org/en/4.7/classes/class_color.html)

Flag the experiment if the noon road median falls below 5% of the sky median or a sunlit road patch dims less than 10% under heavy cover. These are proposed review thresholds. Walk from the station doorway to the hotplate at midnight. Toggle supply to the repaired lamp with the flashlight off. Reject a wall exterior that brightens as much as the counter. Repeat with the flashlight to check hand and label detail. Record frame times separately from screenshot readback.

### Grounding the 1980 setting

The fixed orbit and oversized full moon are artistic choices. Once a Ukrainian SSR locality, date and map north are chosen, compare solar and lunar azimuth, elevation and illuminated fraction against observer tables for that site in UTC. [JPL Horizons manual](https://ssd.jpl.nasa.gov/horizons/manual.html) Use hourly ERA5 estimates for regional cloud trends. Its 0.25° atmospheric grid cannot establish the precise sky over one street. [Copernicus ERA5](https://cds.climate.copernicus.eu/datasets/reanalysis-era5-single-levels?tab=overview)

<a id="study-10"></a>

## 10 · Crossroads terrain and streaming

**Keep all five ground meshes and their collision loaded.** First measure what blocks the first playable frame. Stream more scenery only if a repeatable traversal hitch or a measured memory limit warrants it. This proposal targets Windows Godot 4.7.2 with GL Compatibility. The engine references cover the 4.7 series.

### Where construction time goes

`scripts/levels/ashfall_startup.gd` paints the menu, then defers a synchronous `ResourceLoader.load()`. After Enter, `scripts/terrain/crossroads_terrain.gd` and `scripts/terrain/crossroads_countryside.gd` build geometry and static triangle collision in their own `_ready()` callbacks. Those children finish before `scripts/levels/crossroads_scene.gd` creates its loading overlay or starts its routes and vegetation timer. [Godot node initialization order](https://docs.godotengine.org/en/4.7/classes/class_node.html)

The root yields between construction stages while `scripts/levels/crossroads_expedition.gd` separately defers station, cases, profile and interface installation. Preserve the input lock through `ready_for_play`, the physics tick and rendered handoff to `play_ready`. New Game starts at South Road z = 450 despite the legacy `ashfall_start_at_police` flag.

`docs/production/AF00_A05_CLEAN_BUILD.md` reports two older Windows loads of 1.063 and 0.864 seconds, followed by construction intervals of 12.7 and 12.5 seconds. Remeasure this checkout. Add start and finish timestamps around resource loading, each terrain builder, collision creation, expedition installation and first controllable draw. Record overlapping intervals on one timeline to avoid double counting.

### Keep ground predictable

`scripts/terrain/crossroads_profile.gd` defines a 360 × 420 m core at 2 m spacing and four adjoining fields covering 1,400 × 1,500 m overall. Its `field_axes()` gives 180 × 210 core cells, two 70 × 210 sides and two 320 × 76 ends. That implies 231,680 ground triangles before roads or props. This count alone says little about frame time. Both builders already cache local samples. If later road and dressing passes repeatedly compute the same heights, test reusing those samples through construction, then free them. Keep triangle diagonals and shared edge samples consistent with `surface_height_at()`. Reserve detailed concave shapes for static ground and favor simple shapes for moving objects. [Godot collision guidance](https://docs.godotengine.org/en/4.7/tutorials/physics/collision_shapes_3d.html)

`scripts/environment/grass/grass_coverage.gd` already streams 16 m cells with one build in flight, a 256-cell target cap, cancellation checks and paced release. If memory pressure persists, extend this pattern to decorative batches first. If terrain needs eviction, keep tiles beneath the player and active actors loaded. Validate destination collision with physics probes before moving anyone or releasing the previous tile. Preserve case state independently of visual residency.

### Test one visible change

Let the scene importer generate mesh LODs for static glTF props, as enabled in `assets/models/crossroads/ar01_rural_mailbox.glb.import`. Inspect silhouettes in wireframe. Runtime shrubs use explicit near and far meshes. Godot culls a MultiMesh as one object and chooses one automatic LOD for all its instances from the bounding box point nearest the camera. [Godot mesh LOD](https://docs.godotengine.org/en/4.7/tutorials/3d/mesh_lod.html) Manual visibility ranges instead measure from the box center. [Godot visibility ranges](https://docs.godotengine.org/en/4.7/tutorials/3d/visibility_ranges.html) Compatibility lacks built-in range crossfades. Keep fade mode disabled and try matching hysteresis margins separately if the meshes repeatedly switch near the cutoff. [GeometryInstance3D fade modes](https://docs.godotengine.org/en/4.7/classes/class_geometryinstance3d.html)

Compare the current 55 m shrub groups against 27.5 m subdivisions made only in `scripts/levels/crossroads_scene.gd` during `_create_batches()`. Retain the original key for mesh variants and the original placements for woodland exclusions. Hold the 32 m switch and 175 m cutoff fixed. Smaller groups may reduce conspicuous swaps but increase submissions. Leave `Countryside` and `DistantLandscape` tree generation disabled as authored in `scenes/levels/crossroads.tscn`.

### Loading safeguards and acceptance

`docs/production/AF00_A04_STARTUP_PHYSICS.md` records earlier shutdown leaks with threaded loading. The cause remains unresolved. Keep the current loader as the control and check shutdown logs on both runs. If file loading dominates, test one `load_threaded_request()`, poll `load_threaded_get_status()` once per frame, handle failure and call `load_threaded_get()` only on `THREAD_LOAD_LOADED` to avoid blocking. [ResourceLoader](https://docs.godotengine.org/en/4.7/classes/class_resourceloader.html) If generation dominates, give workers private numeric arrays. Reject obsolete results and keep scene attachment, shared materials, collision and GPU uploads on the main thread. [Godot thread safety](https://docs.godotengine.org/en/4.7/tutorials/performance/thread_safe_apis.html)

Use `tools/Measure-CrossroadsWalk.ps1` at 1080p with normal audio, one cold and three warm runs per revision. Record a separate guided walk both ways through the same shrub transition with the flashlight on. Compare footage, draws, primitives, p95 and p99. Check Windows working set and GPU memory at the same resting view over ten real returns. Reject missing shrubs, new hitches, unexplained memory growth or failures in `tests/smoke_anchor_startup.gd` and `tests/smoke_anchor_physics.gd`. Retain the simpler grouping if gains fall within run variation and swaps look equivalent.

<a id="study-11"></a>

## 11 · Bringing hard-surface models from Blender into Godot

**Start with one working locker door.** It tests scale, hinges, materials, collision and reimport in a room the player can actually enter. Keep existing meshes that already fit. For new assemblies, give Blender ownership of geometry and a Godot scene ownership of interactions. Validate on Ashfall’s Windows build with Godot 4.7.2 and GL Compatibility. The engine references below cover the 4.7 series.

### Choose a handoff format

Default to binary glTF 2.0 (`.glb`) for assemblies. Use text `.gltf` when reviewing node changes or sharing separate textures justifies tracking the companion files. Direct `.blend` import speeds local iteration but calls Blender during import. Ashfall’s Linux acceptance workflow installs Godot without a Blender step. Keep OBJ for individual meshes whose pivots and materials already live in Godot. OBJ lacks scene pivots, a second UV set and PBR material support. [Godot’s format comparison](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html)

Follow `assets/crossroads_props/source/` for working files. It contains `.gdignore`, a Blender source and a generation script that names Blender 4.5. Record the actual Blender and exporter versions per asset. Keep scratch exports in `authoring_output/`. Promote the selected export, texture dependencies and reviewed `.import` files to `assets/models/<area>/`.

`assets/models/crossroads/ar01_rural_mailbox.glb` reports Blender I/O v4.5.48. Its three embedded PNGs match the three neighbouring PNGs byte for byte. Choose one master for each texture and check the extraction settings before reimporting. This comparison establishes source duplication only.

### Protect gameplay during reimport

- Work in metres. Apply rotation and scale, check face orientation, and triangulate before baking. Export the same triangles, normals and tangents. For upright props, Blender’s −Y front maps to Godot’s +Z. A camera looks down −Z. [Godot’s model export guidance](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_3d_scenes/model_export_considerations.html)
- Use a ground-contact origin for freestanding objects and the hinge axis for a swinging assembly. Keep an imported visual beneath a stable `.tscn` parent. Preserve child names and external material overrides across full reimports. Enable generated levels of detail on distant scenery and inspect thin edges before accepting simplification. [Godot’s scene import settings](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/importing_3d_scenes/import_configuration.html)
- Keep attachment points in the parent scene. In `scenes/equipment/flashlight.tscn`, preserve `Grip`, `Emitter`, `WorldCollision` and `Geometry/Diode`. The held version in `scripts/player/crossroads_arms.gd` aligns to the grip and removes the world emitter and collider.
- Parent primitive collision shapes directly to the moving physics body. Keep handles and vents visual. Reserve simplified concave collision for fixed architecture. [Godot’s collision guidance](https://docs.godotengine.org/en/4.7/tutorials/physics/collision_shapes_3d.html)

### Make surfaces reusable

Try a shared trim sheet for repeating folded metal lips, painted faces and rubber seals. Run UV strips along each edge at consistent scale, pad adjacent bands and check distant mip levels for bleeding. Keep labels and distinctive dents separate to avoid obvious repeats. A production example shows how one artist reused tiled bands across large interiors. [Ferran Adzarà Hernández’s environment breakdown](https://ferranadzarhernndez.artstation.com/projects/G8q4YN)

Measure draw calls separately. `scripts/architecture/police_station_static_batches.gd` excludes meshes with material overrides from its static batches. Check eligibility before applying overrides across a whole wall kit.

Use sRGB for base colour and emission. Set Blender normal and mask textures to Non-Color. Bake tangent-space normals with +Y up. For a packed linear texture, use red for occlusion, green for roughness and blue for metallic. Explicitly bind the occlusion input too. [Khronos glTF material specification](https://registry.khronos.org/glTF/specs/2.0/glTF-2.0.html)

Crossroads has no `LightmapGI` node. Defer baking. A future static room would need separate, non-overlapping UV2 islands and an editor machine supporting Forward+ or Mobile for the standard baker. Keep moving doors outside the bake. [Godot’s lightmap requirements](https://docs.godotengine.org/en/4.7/classes/class_lightmapgi.html)

### Acceptance test for one panel

1. Record the baseline in `scenes/buildings/crossroads_police_station.tscn`. The source `assets/models/safehouse/police_station_locker_door_face.obj` has 160 triangles and measures 0.400 × 1.740 × 0.050 m, matching collision box `PS4Shape22`.
2. In a test copy, round-trip that geometry through Blender as GLB. Instance the imported scene under `Interiors/StaffBreakRoom/Locker/Locker0/Leaf`, replacing only the visual panel. Keep `Locker1` as the control. A GLB scene cannot fill the original `ArrayMesh` slot directly.
3. Reimport twice. Allow at most 1 mm of size drift per axis for this trial. Run `tests/smoke_police_station_asset.gd`, then open and close both lockers in Crossroads. Sweep the flashlight across them near and far. Reject shifted hinges, broken prompts, reversed highlights, material loss or a blocked swing with clear space.

These measurements establish game fit. Period accuracy still needs a dated Ukrainian SSR photograph or catalogue entry. Flag the 2001-era reference identified in `scripts/architecture/retail_cash_register.gd` before using that prop for 1980 art direction.
