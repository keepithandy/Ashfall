# MP-00 / MP-01 — initial spatial foundation

Baseline: `88f8950aa766550077b63b2fdeb95ba97ad1d92f`. The [source-coordinate map](spatial_baseline.svg) and [registry](spatial_baseline.json) capture 12 existing residential centers, five destinations, civic anchors, candidate creek, original route coordinates and 21 mission source IDs. Proposed district boundaries and envelope are planning overlays. Map house symbols are schematic. Route lengths are horizontal source polyline distances, not walked distances.

## Physical terrain
- Preserve the 360 × 420 m central grid and existing house, road, spawn, mission and extraction anchors.
- Subdivide outer field intervals inside the 750 × 1,000 m planning envelope to at most 5 m spacing; retain every old knot and shared 2 m core borders. Outer world remains 1.4 × 1.5 km.
- Six asymmetric valley shoulders fade to zero at the original seam, paved corridor and distant transitions.
- Cache field vertex heights and preallocate index buffers. Actual vertex and triangle counts are printed at runtime; no measured performance claim.
- No new homes, second crossing or mission changes.

## Acceptance
Run Godot headless with `--path . --script res://tests/smoke_crossroads_masterplan.gd` for grid, seam and ray collision checks. Run `--path . --script res://tools/survey_crossroads_masterplan.gd` to write physical elevation samples and cross sections in `user://masterplan_survey`. Neither has been executed here. Engine import, collision, creek walkthrough, actual contour survey, performance and Windows visuals remain open. No phase completion or 1:1 visual acceptance claimed.

Next: inspect surveyed cross sections and actual terrain captures, validate creek and bridge, then revise terrain and planned property/road placement against the approved concept. Main remains unchanged.
