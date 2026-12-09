# Playtest 0.3.0-playtest.1 / vehicle refit

December 6, 2026. This checkpoint wraps the current work for owner playtesting. The full Production Asset Overhaul remains unfinished. The vehicle exteriors still have simple, boxy silhouettes; this is a functional and visual review candidate, not final vehicle art acceptance.

## What is in this version

The earlier surface, foliage and twelve-home architecture checkpoints are retained. All six parked vehicles now have shaped tyre sidewalls, modeled tread, dished steel rims with actual vent openings, brake drums and quieter paint variation. Body shells have curved section interpolation, beveled edges, lower panels and door seams. Both saloons, both hatchbacks and the delivery van have visible modeled cabins: seats, dashboard, gauges, steering, console and pedals. The van has an opaque cargo body. Static surfaces are merged by material while clear glass stays separate. Parking transforms, wheel positions, planting clearances and all six original collision boxes are retained. These vehicles remain parked scenery.

The loading screen is now a readable introduction with the version, Operation 01 objective, field controls and changes to review. Resources load while the introduction is visible. The world starts only after pressing **Enter Crossroads**; the intro also offers **Quit**. The version comes from `application/config/version`, including the window title and engine log.

Downloaded model candidates were inspected locally but are excluded from the game and this checkpoint: their opaque glazing and empty cabins would remove existing interior detail. No new third-party vehicle assets or runtime downloads are introduced.

## Play this checkpoint

Open `project.godot` with Godot 4.7.2 and press **F5**, then choose **Enter Crossroads**. For the separate persistent playtest save profile, run the existing launcher:

```powershell
& tools/Play-Ashfall.ps1 -GodotExe $env:GODOT_EXE -PlaytestProfile
```

The launcher prompts for the engine path if `GODOT_EXE` is unset. This is a playable Godot project checkpoint; a standalone executable has not been exported.

Start at the physical field board near South Road arrival. Accept Operation 01, recover the sealed service records from the Village Utility Station north of the workshop, return to the field board and extract. Review house entrances, drawer use, roof/gable joins, foliage, vehicle glass/wheels and flashlight shadows along the route. The monster and mission remain active in ordinary play. Report the version, location, issue and FPS overlay reading with feedback. The optional recorded audio pack was absent during these checks.

## Validation and preservation

[Local Windows validation](production-assets/pass-03/validation.json) records fourteen checks: 62 script parses, headless and graphical imports, 39 reusable scenes, geometry, rendered intro/startup, sky, ledger (1,732 assertions), persistence/condition (103), threat (54), full traversal/extraction, static audit and both photographic material packs. Geometry checks exercise 20,484 triangles, winding and bounds, including road/farm tyres and wheel vents. The level test verifies the original six collision dimensions and visible cabin glazing. The continuous automated mission route covers 504 m; hostile integration is checked separately.

The final intro/startup/import checks were rerun after adding the versioned intro. The remaining gates cover the unchanged runtime used by the vehicle captures. [Tested file hashes](production-assets/pass-03/tested-files.json) bind the source, assets, presentation and tools to these receipts. Thirty-three other level scripts match baseline `d4ae086039e93097044fefa6854b08e0634e901e`, including every monster and gameplay script. Startup presentation and vehicle art are the two changed level scripts. This is local Windows evidence, not a new CI result or an unaided human mission.

## Visual and timing evidence

The [review archive](production-assets/pass-03/review-index.json) contains fourteen comparison sheets, fourteen selected original PNGs and hashes for 148 frames: 37 identical views in night and neutral inspection lighting, before and after. Cameras cover the front, rear, side, cabin, wheel and overhead view of all six vehicles, plus arrival. The full-resolution raw frames remain under ignored local receipts. The [intro screenshot](production-assets/pass-03/00-intro.png) is an additional engine render. Inspection lighting is diagnostic; the game remains at night.

Three consecutive baseline/current pairs measure 180 arrival frames each after 30 warm-up frames, at 1280 × 720, Compatibility/OpenGL, VSync off, RTX 4080 SUPER / driver 610.60. Player and mission processing are frozen for these art samples. Median of per-run medians: **14.918 → 14.269 ms**. Median of per-run 95th percentiles: **16.517 → 16.703 ms**. The tail does not improve consistently. Arrival draw calls: **14,942 → 13,783** (−7.8%); submitted primitives: **11,016,301 → 11,440,695** (+3.9%). All six timing manifests/logs are archived. These are not gameplay FPS or general performance claims.

Further vehicle silhouette work, public buildings, terrain transitions, species/understory, additional interior props, practical lighting, gameplay performance, audio listening and full art acceptance remain open. Work is being handed over at this bounded playtest checkpoint at the owner's request.
