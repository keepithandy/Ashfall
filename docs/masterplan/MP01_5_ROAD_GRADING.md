# MP-01.5 — Road grading and transitions

## MP-01.5.1 — Existing road mouths and grade survey

- Snap north and south gravel track mouths to the paved spine at their existing Z coordinates, retaining all interior knots. Flare track widths from 3.25 m to a maximum 4.65 m locally, tapering over 11 m.
- Lower sidewalk geometry and collision using a shared junction crossing mask, preserving the existing two residential cuts. Gravel footsteps take priority at track crossings outside the asphalt core.
- Local shoulder cut/fill is capped at ±0.18 m, feathered away from the paved core. No new walk surface or independent road collider; no station, house or mission relocation.
- Regression checks cover junction alignment, crossing audio, cut/fill bounds and station exclusion. A road station exporter reports longitudinal grades, crossfall and approximate 10 m grades for the main road, tracks and agricultural access. Targets of 8% and 12% are design aims, not proven compliance.

Run `godot --headless --path . --script tools/survey_crossroads_roads.gd` and `godot --headless --path . --script tests/smoke_crossroads_surface_routing.gd`. CSVs under user://masterplan_survey. Engine runs, actual collision, visual review and player traversal remain outstanding. New branch lanes and cross-village links belong to MP-03; this pass retains the existing network. Next MP-01.5.2: targeted grade and shoulder corrections informed by measured profiles.

## MP-01.5.2 — Civil infrastructure pilot

- Apply a bounded, smoothly feathered grade adjustment to the existing central/northern road only (Z -190 to 75 m). No route knots, south hill, police station, track junctions, or outer seams changed. Small longitudinal smoothing is capped at 60 mm. Nominal center-to-edge crown 50 mm and shoulder drop 35 mm are analytical design values, not measured mesh compliance.
- Four separated shallow verge depressions (three west, one east), maximum analytical drainage contribution 140 mm, outside the sidewalk; fade at known residential entries. Overall added grade delta capped at ±220 mm. No simulated flow, connected drainage system, culvert or new collider. Existing shared physical terrain and terrain-following road meshes remain authoritative.
- Road survey now exports road_cross_sections.csv with 15 signed X offsets every 2 m from Z -200 to 200; compare actual triangle-derived heights, candidate delta and drainage mask. Run against the merged baseline and candidate; the new exporter is on the candidate only, so use the same exporter in a temporary baseline checkout with the two candidate-only columns omitted for comparable physical heights.
- Source assertions cover nominal crown, bounds, corridor exclusion, verge clearance and protected approach masks. Actual terrain crown, grades, drainage direction, performance, navigation, Godot import, screenshots and Windows acceptance remain unverified. Refine based on survey before widening the works or marking the gate complete.

## MP-01.5.3 — Existing residential and civic frontages

- Centralize the exact twelve existing residential approach polylines; use them for gravel mesh construction, roadside crossing detection and logical footstep routing. Record three commercial spine frontage locations and two existing public paved crossings, retaining farm-track aprons and the police entrance unchanged.
- Lower sidewalk mesh and its existing collision at frontage crossings, omit slab joints through crossing centers and interrupt lined runoff where it overlaps shared crossing masks. Retain older south-hill cuts. No new collider or route knots.
- Add an extra bounded ±120 mm shoulder transition only within the previously active central/northern grading corridor and exclude frontage crossings from the verge drainage depressions. Actual mesh crossfall and approach gradients are not yet measured; combined terrain changes are not bounded by the earlier MP-01.5.2 individual cap alone.
- Export residential_approaches.csv (physical terrain heights and longitudinal grades at ≤0.5 m spacing), alongside the existing road survey. Regression source assertions cover all twelve path endpoints, frontage masks, footstep categories, bounded individual grade adjustment and station exclusion.
- Commercial coordinates mirror the existing apron dimensions; revisit source registry unification in MP-01.6. Source-only candidate: no Godot runtime, player traversal, collision, screenshot or performance evidence. Next MP-01.6 actual terrain comparison; do not claim MP-01 acceptance without engine results.
