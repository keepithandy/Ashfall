# Ashfall Grass Coverage V1

Reusable 3D grass scene, now installed in Crossroads. The asset also remains independently placeable.

## Use
- Drag `scenes/nature/grass/ashfall_grass_coverage.tscn` into a scene. Use unit scale and no rotation; set Width / Depth in metres, move the node to the coverage centre. Crossroads world-aligned terrain is the default. Flat local mode is available for isolated reviews.
- Starting values: 360 × 420 m, 32 small clumps/m², 16 m chunks, 25/60/120 m near/mid/end distances, 0.15 m nominal blade scale, wind 0.4. Each near clump has seven tapered geometry blades, middle four, far two. Styles short, meadow, overgrown and woodland. These are proposed, not benchmarked.
- Full proposed Crossroads settlement envelope: 750 × 1000 m. Larger countryside: 1400 × 1500 m (centred on world origin). Geometry streams near the current camera, with nearest-chunk priority, one rebuild per frame by default, 256 resident chunk cap, deterministic placement and no blade collision. At high radii/small chunks, the cap may truncate coverage before the requested distance. Whole-chunk radius decisions can extend geometry up to one chunk diagonal beyond the requested distance. Existing terrain grass material covers beyond geometry; no automatic terrain material replacement.
- Crossroads sampling uses the same core and outer mesh triangles, caches vertices per chunk, rejects steep faces, roads, water/creek, farm crops, civic facilities, legacy houses and available MP-04 reservations. Conservative cell-level masks leave a small buffer. Use local exclusion Rect2s for manually authored geometry; arbitrary obstacles are not detected. Preview in editor is bounded around the node origin. Runtime viewer defaults to active camera or set Viewer Path.
- Crossroads uses one world-centred 1400 × 1500 m instance with 32 clumps/m², 25/60/120 m tiers, 16 m chunks and a 48-degree slope limit. The player node controls residency. Fixed meadow, permanent grass, local grass batches, background grass and the ER-01 mixed stamp pilot are retired from active Crossroads generation; the source assets remain. Trees, shrubs, brambles, ferns, reeds, stones and other ground detail remain. No lighting or terrain-material replacement.

## Test
Open `scenes/nature/grass/grass_coverage_review.tscn` and press F6 for a standalone flat grass field. WASD / mouse, Shift faster, Q/E height, Escape releases mouse. Review density, colour, wind, coverage and distance transitions. The review scene remains independent of the live level.

Run Godot with `--headless --rendering-method gl_compatibility --path . --script res://tests/smoke_grass_coverage.gd`. Check the exact PASS marker and absence of engine errors. The smoke checks deterministic root subsets, exclusions, chunk residency, core/outer terrain height and protected positions. The dedicated workflow checks source and preview with the repository-pinned Godot. The live map now has the full configured coverage rectangle; no claim of measured FPS, Windows visual acceptance or gap-free rendered coverage until playtesting.

Original procedural geometry and shader; reuse the existing licensed terrain texture only in the preview.
