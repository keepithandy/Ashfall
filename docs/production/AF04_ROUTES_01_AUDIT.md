# AF04 ROUTES — ROUTES-01 Current World Audit
Owner approved work packages 01.1–01.7, 2026-12-21. Approval authorizes work, not acceptance.
 
| Phase | Status | Evidence required |
|---|---|---|
| 01.1 Survey reconciliation | Source reconciliation recorded | Pin current revision and reconcile historical receipts |
| 01.2 Terrain | Sampler committed; execution pending | Elevation extrema, slope and depression maps, boundary and plot checks |
| 01.3 Roads | Sampler committed; execution pending | Centerlines, widths, grades, surfaces, junctions, scaled map and defects |
| 01.4 Creek | 01.4.1–01.4.2 profile samplers committed; remaining work pending | Both terminals, depths, bank grades, crossings and collision |
| 01.5 Buildings, districts and landmarks | Approved; pending inventory | Current scene instances, transforms, district assignments, access and landmark visibility |
| 01.6 Spawn and extraction | Approved; pending inventory | Live spawn selection, exclusion zones, extraction triggers and route connectivity |
| 01.7 Collision and traversal | Authorized to proceed; runtime pending | Controller traversal, support, clearance and bidirectional route receipts |
| 01.8–01.10 | Pending | Map, defects and reconciliation |

## Source baseline
See [terrain profile](../../scripts/terrain/crossroads_profile.gd), [masterplan](../CROSSROADS_VILLAGE_MASTERPLAN_V3.md), [entry](AF04_ROUTES_ENTRY.md) and [historical reconciliation](AF04_ROUTE_RECONCILIATION.md). Historical receipts are not current runtime passes.

Profile blob reviewed: b33982f54647c9261861e4fe1779a287c5d0d2bd.
- Active HOMES and RESIDENTIAL_TERRACES arrays are empty; 30 BUILD_PLOTS are reservations, not evidence of constructed homes.
- Police station authored center X=12, Z=181 m; dedicated pad grading. Verify live scene and reception access.
- Creek authored reach Z=-750 to +750 m; pedestrian bridge Z=-20, farm crossing Z=79, bank trail Z=-300 to +300. These are source specifications only.
- Main road, west cart track and east farm lane are authored; physical continuity is unverified.

## 01.5 inventory procedure
1. Trace startup to the active expedition scene and enumerate instantiated building and landmark nodes, including procedural placements. Record scene path, stable identifier, X/Y/Z, orientation, footprint and source revision.
2. Assign north, centre, south, west and east districts; keep creek corridor separate. Distinguish live, reserved, archived, missing and unverified assets.
3. Verify police station, civic/commercial and agricultural destinations against live instances; do not infer presence from legacy documentation.
4. Reconcile all 30 plot reservations and six historical mission anchors with actual geometry and access. Preserve mission and save identifiers.
5. Inventory signage, junctions, crossings, overlook and other wayfinding features. Check visibility in both travel directions and under night lighting.
6. Produce a north-up scaled map, building/landmark ledger and defect register; record runtime evidence and unresolved items separately.

## Acceptance
No geometry changes in this audit. No phase may be marked complete without revision-pinned evidence. Runtime surveys, collision, visibility and Windows playtest remain outstanding. Existing master roadmap gates remain authoritative.

## Approved keyword register
All entries below are authorized for work; none imply completed implementation or acceptance.

### ROUTES-01.1 — Existing Survey & Repository Reconciliation
- Reconcile existing survey tools, current source geometry and historical evidence.

### ROUTES-01.2 — Current Terrain & Elevation Inventory
- 01.2.1 — Measure actual minimum and maximum elevations.
- 01.2.2 — Generate updated elevation, contour and slope maps.
- 01.2.3 — Identify excessively steep terrain and unnatural depressions.
- 01.2.4 — Verify creek termination at actual map boundaries.
- 01.2.5 — Assess terrain suitability for future residential development.

### ROUTES-01.3 — Road, Sidewalk & Pathway Inventory
- 01.3.1 — Main road network inventory.
- 01.3.2 — Secondary roads and agricultural tracks.
- 01.3.3 — Sidewalk continuity and condition.
- 01.3.4 — Pedestrian and wilderness pathways.
- 01.3.5 — Junction connectivity and dead ends.
- 01.3.6 — Road widths, gradients and surface materials.
- 01.3.7 — Road network map and defect register.

### ROUTES-01.4 — Creek & Crossing Inventory
- 01.4.1 — Creek geometry and water elevation inventory.
- 01.4.2 — Northern and southern map boundary inspection.
- 01.4.3 — Creek-bank gradients and erosion assessment.
- 01.4.4 — Pedestrian bridge geometry and collision audit.
- 01.4.5 — Agricultural crossing and approach audit.
- 01.4.6 — Creek-bank trail connectivity.
- 01.4.7 — Water depth and traversal assessment.
- 01.4.8 — Creek network map and defect register.

### ROUTES-01.5 — Buildings, Districts & Landmarks Inventory
- 01.5.1 — Existing building inventory.
- 01.5.2 — Police station and safehouse assessment.
- 01.5.3 — Village district boundaries.
- 01.5.4 — Assessment of all 30 residential plot reservations.
- 01.5.5 — Landmarks and environmental navigation.
- 01.5.6 — Building accessibility and route connections.
- 01.5.7 — Spatial map and defect register.

Subphase breakdowns under approved parent keywords are planning scope, not separate owner acceptance records. Keep all evidence and implementation for this audit in PR #110; no merge until authorized.

## ROUTES-01.6 — Wilderness Spawn & Extraction Mapping
Owner approved 2026-12-21.
- 01.6.1 — Trace active startup and randomized wilderness spawn selection.
- 01.6.2 — Map spawn candidates and exclusion zones; verify all spawns outside village.
- 01.6.3 — Audit terrain support, collision, water and boundary clearance.
- 01.6.4 — Inventory live extraction triggers, prerequisites and destinations.
- 01.6.5 — Map connections from spawn regions to village and extraction via four route families.
- 01.6.6 — Record seeded spawn trials and extraction traversal evidence; flag unreachable or unsafe candidates.
- 01.6.7 — Produce scaled spawn/extraction map and defect ledger.
Preserve randomized wilderness spawning and existing extraction mechanics. Do not publish invented coordinates or claim runtime acceptance from source alone.

## ROUTES-01.7 — Collision & Traversal Assessment
- 01.7.1 — Reconcile active player collision shape, movement limits, floor detection and collision masks with survey tooling.
- 01.7.2 — Inspect terrain support, road seams, sidewalk curbs, steep slopes and boundary collision.
- 01.7.3 — Audit bridge decks, ramps, creek banks, gates, doors and police station access.
- 01.7.4 — Traverse each route family in both directions using the active player controller; record start/end, elapsed time, stalls, falls and unintended clipping.
- 01.7.5 — Repeat representative routes under normal survival load, darkness and threat conditions; distinguish isolated geometry tests from gameplay tests.
- 01.7.6 — Reconcile historical linked-walk receipts with current geometry. Historical grounded runs are not current passes; sparse samples do not prove continuous collision support.
- 01.7.7 — Record revision-pinned evidence and defects with coordinates, reproduction steps, severity and affected route; leave untested segments explicitly unknown.

Acceptance requires current controller evidence, including both creek crossings and police reception access. Preserve existing movement and geometry during the audit; repairs belong to subsequent reconstruction phases.

## ROUTES-01.1 / 01.2 implementation receipt
Baseline main commit 409845818962178f51a68de78d6b187efea54864 (PR creation); reviewed profile blob b33982f54647c9261861e4fe1779a287c5d0d2bd and legacy masterplan survey blob 2f636ed153c68979de5d49b12f450082cd51681d.
The legacy survey covers only the central 750 x 1000 m rectangle, uses retired HOMES for anchors and samples obsolete creek terminal stations 320–370 m. Historical linked traversal and plot grades are retained as historical evidence only.
New tool: tools/survey_af04_terrain_inventory.gd (commit 7ba2e71). Run from project root:
```powershell
godot --headless --path . --script res://tools/survey_af04_terrain_inventory.gd
```
Outputs under user://af04_terrain_inventory: elevation_grid.csv, terrain_elevation.png (5 m contours), terrain_slope.png, terrain_depressions.csv, residential_suitability.csv, creek_boundary_audit.json and terrain_summary.json. North up, 5 m sample spacing, authored outer rectangle 1400 x 1500 m. Summary records profile SHA256 and engine version. Screening thresholds are provisional: slope >30%, local four-neighbor pit >0.5 m, plot relief >1 m or approach grade >12%. These are review flags, not construction acceptance; natural creek depressions may be flagged. Sample extrema are not exact continuous extrema. Live scene boundaries, mesh collision and water termination remain unverified. Tool not executed or parser-tested in this session; do not mark acceptance complete until outputs are reviewed.

## ROUTES-01.3 implementation receipt
Commit 5584168 adds tools/survey_af04_road_inventory.gd. Run from the project root:
```powershell
godot --headless --path . --script res://tools/survey_af04_road_inventory.gd
```
Outputs in user://af04_road_inventory: road_samples.csv, road_ledger.csv, road_review_flags.csv, endpoint_connections.csv, road_network.svg, road_summary.json.
Samples authored centerlines at intervals no greater than 1 m, reports length and terrain grade, and screens endpoint proximity to other routes. Provisional review thresholds: 8% main road, 12% other paths, 3 m endpoint proximity. Proximity is not proof of junction connectivity; legitimate dead ends may be flagged. Sidewalk reference is not actual sidewalk offset; bridge grades are terrain rather than deck measurements. Reserved plot approaches are not confirmed constructed paths. Live materials, widths beyond known constants, interior junctions, wilderness paths not authored in the profile, and collision continuity require additional live scene inventory. Tool not parser-tested or executed; no generated results or acceptance claimed.

## ROUTES-01.4.1 implementation receipt
Commit 4dffaa8 adds tools/survey_af04_creek_inventory.gd.
Run: `godot --headless --path . --script res://tools/survey_af04_creek_inventory.gd`.
Outputs under user://af04_creek_inventory: creek_longitudinal.csv, creek_sections.csv, creek_summary.json. Samples authored creek centerline every 1 m across the full 1500 m reach, cross sections every 10 m with 1 m offsets to ±30 m, signed water-minus-terrain depth, bank and flood widths, centerline length and water elevation extrema. Negative depths indicate profile review candidates, not confirmed dry mesh. Cross-section extent is a provisional sampling window. Profile SHA256 recorded. Parser and runtime execution pending; no measured results or live water/collision acceptance claimed. No geometry modified.

## ROUTES-01.4.2 implementation receipt
Commit 7ad4d0e extends the creek inventory tool with both terminal approaches, sampling the final 30 m at 1 m intervals and transverse offsets ±20 m at 1 m intervals. Exports creek_boundary_sections.csv and creek_boundary_summary.json; reports signed center depth extrema, nonpositive center samples, edge coordinates and profile strength one metre beyond each authored terminal. These are provisional sampling windows. Actual live mesh edges, visual termination, water continuity and collision are unverified; parser/runtime execution pending. No geometry changed.

## ROUTES-01.4.3 implementation receipt
Commit f892b97 adds bank-gradient screening to the creek inventory tool, invoked after the boundary survey. Samples both banks at 5 m longitudinal stations and 1 m transverse offsets through the larger authored bank/flood width plus 5 m. Outputs creek_bank_gradients.csv and creek_bank_summary.json with signed outward and along-bank grades, second-difference curvature proxy, coordinates, review flags and profile hash. Provisional review thresholds: absolute outward grade >=50%, along-bank grade >=30%, absolute second height difference >=0.5 m at 1 m spacing. These are geometric screening heuristics, not erosion predictions or traversal acceptance. Godot parser/runtime execution, actual mesh, soil/erosion and collision verification remain pending. No terrain changes.
