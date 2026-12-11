# MP-03.1 — District lane reconstruction candidate

Staged on PR #67. The existing paved spine and both legacy back tracks remain in place. This additive step changes connectivity, not the existing home count or mission route.

| Lane | Nominal width | Alignment / purpose |
|---|---:|---|
| WestResidentialLane | 3.2 m | Spine Z -50 to west cart track Z -55; between existing west plots |
| NorthHamletLane | 3.2 m | Spine Z -132 to east lane Z -138; future northern homes |
| CentreEastLane | 3.2 m | Spine Z 27 to east lane Z 31; village center and eastern district |
| EastHillsideSpur | 2.8 m | East lane Z 31 to X 137, Z 45; future hillside lots, currently dead-end |

Shared source paths drive gravel strips, route clearance, audio classification and sidewalk/runoff interruptions. Base-profile crossfall correction is capped at 0.18 m, with exclusions near original roads, parcels and occupied homes. Main asphalt retains priority. No new collision strips; existing terrain supplies physical walking surface, with existing sidewalks lowered at new mouths. Grass routing updated independently of the tree masks. Original tracks have not been removed; no new homes, police or mission changes.

## Verification

Road survey now includes the four lanes; source smoke asserts endpoints, connectivity, material routing, terrain bounds and residential anchor exclusions. Existing integrated smoke counts and gravel material checks updated. These are authored but not run. Inspect actual junctions for utility poles, wayfinding, fences, parked vehicles, terrain irregularities, material overlap and slopes. No turning courts, road signs, full route graph or final property allocation yet. Do not infer walkability from source geometry. MP-01/02 runtime acceptance also remains open. Next: MP-03.2 junction mouths, clearance and detailed route-network evidence.

## MP-03.2 — Junctions and roadside infrastructure candidate

- Add 0.85 m half-width flares at district lane starts and the three through-lane ends, tapering over 9 m. Use a single half-width profile for gravel meshes, clearance/material routing, mouth grading and cross-section survey. Widen the hillside terminal pocket to a nominal 7.0 m maximum and the new farm headland pocket to 5.4 m; both are tapered gravel maneuvering areas, not verified vehicle swept paths.
- Add WestFarmHeadland, a short 3.0 m nominal branch from the existing west cart track at Z -177 to (-108,-180), north of the existing cultivated crop parcel. A future western farm plot can use this access; it is not an additional creek crossing.
- Relocate the existing NorthernDeliveryVan from Z -135 to -143 at the same roadside offset to clear the NorthHamletLane mouth. Keep all vehicle identities, gameplay, utility pole sites and occupied buildings. Add three physical direction posts and include the five district lanes on the existing community board.
- Add low lined drainage-end visual treatments outside the new mouths; do not claim a buried pipe or hydraulic connection. Existing terrain supplies road collision. Shared mouth grade correction uses the existing bounded frontage pass.
- Extend the integrated smoke's wayfinding counts, source lane endpoint and width assertions, and road survey cross-section width. Godot has not been executed; actual clearance from fences, sign supports, utility poles, vehicle collision, road grade, drainage continuity and turning space remain unverified. No painted center lines on these unmarked gravel rural lanes. No mission relocations or new lot geometry. MP-03 acceptance remains open.

## MP-03.3 — Residential street preparation candidate

- Four additional gravel streets: HamletBackStreet, NorthWestCottageLane, SouthEntranceBranch and SoutheastOrchardLane. Shared registry, terrain grade masks, flare profiles, grass/tree exclusions, footsteps, map board and survey integrate them without relocating homes, the orchard, police or mission sites.
- Two terrain-following pedestrian links: WestLaneCreekLink ties the western residential lane to an exact east-bank creek trail station; HamletFootLink connects the northern back street to the existing east farm lane. No new bridge or collision surface. Gravel path audio and planting clearance use the same shared path.
- [Preliminary frontage study](residential_frontage_candidate.json): 16 minimum additional center reservations (5 north, 1 centre, 3 south, 3 agriculture, 4 east); 8 optional places unallocated. Computed nearest designated road center points, plan lengths, district polygon membership and distance to existing home centers from source coordinates. These are not accepted lots or built driveways. Flagged center checks: none under the coarse source-only criteria. Physical frontage access, lot/foundation clearance, actual grades and private boundaries must be reconciled in MP-04. Existing crop, pasture and orchard retain priority.
- Source smoke covers street and pedestrian endpoint links, clearance/material routing and integrated mesh inventory. Road survey includes pedestrian paths. No Godot runtime or actual walk-time evidence; route graph analysis will need explicit junction splitting and collision/controller checks. Old back tracks remain intact. Next MP-03.4 route graph and clearance closeout before district geometry.

## MP-03.4 — Road network closeout candidate

- [Source centerline graph](road_network_candidate.json) models 232 nodes and 239 edges across the village road, district streets, pedestrian links, bank trail and crossings; 232 nodes reachable from the southern spine in this analytic model. Endpoint contacts split existing segments at 12 mm numerical tolerance. Main road clipped to legacy north/south junctions; building access and private paths excluded. Disconnected nodes are explicitly retained.
- Southern spine Z 181 to utility spine Z -83: direct paved route 266.12 m; shortest modeled route 266.12 m; illustrative fivefold spine-penalty alternative 482.26 m (50.05 m on spine). Not actual extraction distance or elapsed walking time; no measured threat risk. Preserve all existing mission routes.
- Source corrections: broaden district-lane station masks for flared edges and add district paths to outer vegetation exclusion. Integrated smoke now samples actual scene collision every ≤2 m along the 11 new streets/walks at body height; logs blocker coordinates and colliders. This is a sampled sphere check, not a movement-controller acceptance.
- Frontage registry now flags 7 sites requiring explicit reconciliation (terminal access, outer terrain or creek corridor). New survey emits actual physical-profile elevations and straight/maximum local approach grade estimates for all 16. No new driveways or boundaries built.
- MP-03 source closeout staged. No Godot execution here, no actual traversal/clearance/grade/visual acceptance. MP-01/02 acceptance remains open. Proceed to MP-04 parcel/district design only while preserving these hold points.
