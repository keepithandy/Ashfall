# AF04 ROUTES — ROUTES-01 Current World Audit
Owner approved work packages 01.1–01.5, 2026-12-21. Approval authorizes work, not acceptance.
 
| Phase | Status | Evidence required |
|---|---|---|
| 01.1 Survey reconciliation | Preliminary source review | Pin current revision and reconcile historical receipts |
| 01.2 Terrain | Approved; pending measurements | Elevation extrema, slope and depression maps, boundary and plot checks |
| 01.3 Roads | Approved; pending inventory | Centerlines, widths, grades, surfaces, junctions, scaled map and defects |
| 01.4 Creek | Approved; preliminary source review | Both terminals, depths, bank grades, crossings and collision |
| 01.5 Buildings, districts and landmarks | Approved; pending inventory | Current scene instances, transforms, district assignments, access and landmark visibility |
| 01.6–01.10 | Pending | Spawn/extraction, traversal, map, defects and reconciliation |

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
