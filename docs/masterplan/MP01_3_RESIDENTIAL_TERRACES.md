# MP-01.3 — Residential terraces and foundation transitions

Reference: [approved V3 masterplan](../../concept-art/01-crossroads/crossroads-village-masterplan-v3.png). The existing map's straight alternating homes are not the final target: V3 shows settled yards fitted to terrain and irregular garden terraces, enclosed by wooded slopes. Begin with actual existing lots, not new buildings or unapproved relocations. Blue Sill's existing hillside bench and access paths remain unchanged.

## First pilot batch
| Existing residence | Grade direction relative to pad | Scope |
| --- | --- | --- |
| SouthWhiteYard | Low rear garden | Feathered earth bench beside rear passage |
| WornWhiteHouse | Low rear garden | Gentle drainage pitch |
| BluePorchNorth | Slightly elevated garden | Shallow cut/fill |
| OchreCollapsedFence | Low rear garden | Uneven rear edge and soft shoulder |
| LastGreenCottage | Low rear garden | Working garden grade |
| NorthernWhiteResidence | Slightly elevated garden | Northern hamlet pilot |

The existing floor and foundation datums are not moved. A bounded grade adjustment (no more than 0.85 m cut or 0.65 m fill before feathering) is applied only in a rear garden mask inside the existing plot. It respects actual rotated foundation extents, a multi-metre apron, front approach, rear passage and fence edges. All visual and collision height consumers still sample the same 2 m terrain. No new walls, stairs or house models are added; use measured grade to decide where masonry retaining walls are necessary in the next pass, rather than placing them arbitrarily. Existing roads, creek and civic locations are unchanged.

## Review / acceptance
- Compare `height_at` with MP-01.3 enabled/disabled to detect any unintended height changes at protected anchors and verify every pilot has a real terrain adjustment. Existing masterplan ray tests now include each pilot garden.
- Survey exporter writes `residential_terraces.csv` with actual interpolated height and analytic before/after/delta/mask for each pilot. Inspect slopes and decide which yards need retaining faces or drainage.
- Walk each front entrance, rear gate and garden. Inspect house walls, thresholds, fencing, planted objects and possible floating fixtures with actual engine images. Review the six sites together against V3 before expanding to the other properties.
- No engine execution, actual screenshots, or traversal verification in this session. MP-01.1/01.2 remain pending visual acceptance. MP-01.3 remains an open candidate on PR #63; main stays untouched. Additional properties and district relocations are deferred to the approved later phases.

## Second pass — terrain-fitted garden stonework and transitions

- Revised garden pitch to drain away from the house, widened the working terrace mask, and added a shallow swale near the rear shoulder; previous foundation, fence and access masks and cut/fill caps remain.
- Six pilot properties now have short irregular wall paths, well outside the foundation and rear gate corridor. Each section samples the physical mesh on both sides and at both ends. Sections with at least 0.14 m measured cross-grade are classified as low retaining sections; flatter ones become low garden edging. Sections exceeding the permitted 0.52 m sampled relief are omitted, not treated as supported structural walls. Height and footing are fitted to the terrain. These are game geometry, not engineered real-world retaining designs.
- Individual staggered rounded stone courses and capstones use existing weathered stone and concrete materials; buried backing closes joints, a continuous box collider covers each section. Shared meshes are instanced per plot. No new textures or models from third parties. Wall strips are reserved in general grass/tree placement. Short ends remain open; no change to fence gates, road geometry or house datum. Scattered low grass beyond the garden/fence blends the working yard into the surrounding meadow.
- Run `res://tests/smoke_crossroads_residential_terraces.gd` alongside the masterplan smoke to inspect wall placement, metadata and actual physics ray intersections. Runtime counts of accepted/retaining/skipped sections and plant clumps are logged, not assumed. The exact count of retaining sections is not yet verified. No Godot render, import or player traversal was executed here. Inspect all six gardens, check existing fixture clearance, drainage and gate approaches in game before visual acceptance. MP-01.3 remains open; PR #63 stays staged.

## MP-01.3.1 — Working garden access and grade-driven treads

Reviewed the approved V3 PNG: narrow practical paths curve around irregular garden parcels, rather than a formal suburban sidewalk. Add a packed-grit garden path at each of the six pilot lots, from the existing rear gate to the open end of the garden terrace. The mesh follows the original triangle heightfield at approximately 0.24 m longitudinal intervals; no new earth grading, door locations, fence openings or wall paths. The shared path definition reserves clearance from vegetation and classifies gravel footsteps with existing audio. Short fieldstone treads are generated only where sampled grade warrants them, with a conservative 0.185 m maximum sampled lip (existing controller step limit 0.29 m). Flat paths remain grit; steep or unfit candidates are skipped. No promised number of treads. Added actual collision ray probes, wall-clearance checks, gate connection and audio classification to the residential smoke. Run the residential smoke plus existing movement and masterplan tests; inspect actual paths, masonry, foliage and player traversal in both directions. Engine tests and renders have not been executed in this session; V3 visual acceptance is still open. No new homes, main merge, or advancement to MP-01.4.

## MP-01.3.2 — Remaining residential lots

Extend the shared terrain, wall, access and meadow system to LonghouseNorthGarden (firewood shelf), OchreOrchard (pitched orchard shoulder), BrickAndLeanTo (gentle workyard), GreenWellsYard (drainage shoulder), and TheOldBrick (equipment shelf). Each has distinct grade offsets, pitch, wall run, path width and swale depth; orchard margins receive more meadow attempts and working yards fewer. Existing garden fixtures remain in place. Eleven ordinary lots now participate; BlueSillSouth retains its existing bespoke hillside grade and access. Coverage assertions prevent duplicate or missing ordinary lots. Existing collision and survey loops automatically include the added sites. No claim of actual rendered appearance, accepted wall counts, fixture clearance or traversal: Godot unavailable. The V3 written reference was inspected; the original PNG was not visually reopened during this pass. Next: MP-01.3.3 full property fixture clearance, foundation and gate survey, and individual garden dressing based on actual captures. No merge to main.

## MP-01.3.3 — Residential integration, first implementation

- Finish the actual existing Foundation/Surface meshes on white, green and ochre house variants with distinct damp fieldstone courses and mortar. Existing foundations and collision remain untouched; modular houses do not receive an invented foundation mesh.
- Surface-following shallow infiltration swale details use the earlier terrace grade, vary reach by property, and use wet earth/grit shading with irregular edges. No connected storm drainage or water simulation; segments conflicting with walls/access are omitted. No new terrain modification in this pass.
- Differentiate cultivated garden row count/spacing, soil finish and missing vegetation according to existing garden uses. Existing fixtures remain. Exclude swales, stone walls and access from additional vegetation and litter; prevent homestead trees/shrubs from being placed in those corridors.
- Extend focused smoke to inspect swale reservations and physical height alignment. Runtime tests, actual full-fixture clearance, modular foundation survey and visual review still pending. The written V3 reference was reopened; binary artwork retrieval failed, so no claim of new visual comparison. No merge to main. Next: finish targeted foundation and fixture audit before MP-01.4 agricultural terrain.

## MP-01.3.4 — Foundation and fixture closeout candidate

- Added a dedicated actual-prefab collision-box foundation/slab survey for all twelve residences, including both modular floor plans and the utility slab. Reports measured terrain-to-bottom gaps and top elevations; a successful exit certifies coverage only, not acceptable gaps or player traversal.
- Wood stores now use the highest sampled footprint terrain as their level datum, with individual grounded timber feet at the existing support locations; no horizontal relocation. Swale strips reject segments whose corners enter protected path/wall/road margins, not just their centers. Added corner-level regression assertions.
- Run `godot --headless --path . --script tools/survey_crossroads_foundations.gd` and the residential smoke. Review CSV and actual fixtures before acceptance. No engine run, new render, or full fixture clearance claim. MP-01.3 implementation closeout candidate; owner approved proceeding to MP-01.4 without merging main. Residual runtime/visual acceptance stays open.
