# MP-01.4 — Agricultural landscape, initial candidate

Following MP-01.3.4 owner approval. Preserve all existing buildings, missions, police safehouse, routes, terrain elevations, creek and save rules.

| Parcel | Authored bounds (X/Z metres) | Purpose |
| --- | --- | --- |
| Western cultivated field | -82 to -62 / -164 to -118 | Narrow worked ground, irregular row edges and grass headlands |
| Southern western pasture | -82 to -61 / 118 to 167 | Open grass parcel, no random woodland |
| Eastern orchard | 65 to 85 / -94 to -50 | Three staggered rows of low mature trees, with missing slots and grass lanes |

The soil and pasture finish is integrated into the existing terrain shader; physical collision and elevations are unchanged. Crop ground uses existing texture assets and soil footsteps. Random woodland and general decoration are reserved away from these parcels; dense grass is excluded only from the cultivated surface. Orchard uses existing collidable trees, shared crown meshes and grounded roots, rejecting candidates on excessive slope or near existing infrastructure. The candidate coordinates were selected from the repository route and property schedule, not owner-approved surveyed parcels.

Run `godot --headless --path . --script tests/smoke_crossroads_agriculture.gd` to check clearance, ground alignment, orchard placement and surface classification. Actual slope/parcel occupancy, engine import, screenshots, traversal, GPU timing and sound remain unverified. No full CI dispatch or main merge. Next implementation: measure contour gradients and adjust field geometry only where justified, review access to depot and shed, add grounded hedge/field boundary details and purposeful agricultural gates/paths; preserve actual mission access. No new harvest, loot or gameplay rules.

## MP-01.4.1 — Working boundaries and field entrances

- Three track-connected 4.4 m gateway openings, terrain-sampled twin-wheel gravel entrances, weathered gate posts, discontinuous crop/orchard hedges, and a collidable two-rail pasture perimeter. No closed gate or new interactable introduced; the pasture has one planned vehicle entrance. Existing depot and equipment shed stay at their original coordinates; these entrances extend from the existing rural lanes rather than rerouting them.
- Shared local grade smoothing applies only inside the three parcels, capped at ±0.16 m with a 4–7 m interior transition (zero within 3 m of the parcel edges), excluded from the gateways and existing roads. This preserves larger slope direction and the original collision surface; no independent fake floor. Actual before/after elevations must be surveyed. The orchard reserves access from its trees. Grass/decoration and gravel footsteps share the access definition.
- Extended smoke: bounds on grade deltas, protected gate datum, shared audio, strip-to-terrain alignment, ray clearance across each opening. Tests authored, not run. Static route geometry is checked separately; actual terrain slope, fence/vehicle traversal, renders and performance remain open. Next: physical gradient/access survey, landscape comparison and corrective pass before MP-01.5.

Run `godot --headless --path . --script tools/survey_crossroads_agriculture.gd` for one-metre parcel gradients and quarter-metre gate approach profiles in `user://masterplan_survey`.

## MP-01.4.2 — Contour working surfaces and farm service connection

- Select a single cross-row axis from the original parcel-scale central gradient; worked rows are perpendicular to that measured direction, with a stable fallback on nearly level ground. This is approximate contour alignment, not a surveyed contour-by-contour agricultural design. Existing shader edges and terrain collision remain shared.
- Add a short shallow infiltration depression on the eastern crop margin, feathered at both ends, with darker damp ground finish. Combined grade deltas remain capped at 0.16 m. No connected drainage network or water simulation.
- Extend the eastern orchard entrance across the parcel as a working aisle; reuse the access exclusion for tree planting and ground cover. Connect existing depot/shed approaches by a 2.9 m wide continuous ground-sampled gravel service ribbon, without moving either building, changing mission access or adding new collision. Existing terrain remains the walk surface. Footstep and vegetation masks share the new route.
- Added regression assertions for grade bounds, axis normalization, service path height alignment and audio. Static source review only; Godot import, actual gradient, orchard count, traversability and visual acceptance remain outstanding. Review the exact geometry and refine before MP-01.5. Branch from merged PR #63.

## MP-01.4.3 — Working landscape finishing

- Terrain-following loading turnout connected to the depot/shed service link, with vegetation and gravel surface masks. Existing mission approaches unchanged.
- Grounded hollow concrete pasture trough and disused timber loading pallets; clearance and slope guards reject unsuitable positions. No new loot or interactive entities. Sedge clumps follow the crop infiltration margin without filling the working headland. Lower broad orchard silhouettes and distant hedge geometry reuse existing assets.
- Avoid reading shader output NORMAL_MAP as an intermediate; assign once from local blended normal. No elevation changes in this pass. Smoke assertions cover turnout height, surface audio, clearance and drainage dressing. Actual fixture installation counts, engine import, rendering, collision and PC performance remain unverified. Existing MP-01.4 survey and physical acceptance remain outstanding. Next candidate MP-01.5 road grading, after review of this pass.
