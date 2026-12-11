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
