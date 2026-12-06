# Production asset pass 02: residential architecture and joinery

This checkpoint improves all twelve Crossroads homes. The full [Production Asset Overhaul](PRODUCTION_ASSET_OVERHAUL.md) remains active. Baseline: `fe7e651348e46783836959ee879532cad4cb5fa6`, the validated first checkpoint.

## Implemented changes

The refit follows the measured existing shells. Painted plaster replaces broad repeated wall distress, with dirt concentrated near grade. Exterior chalk white, blue, green and ochre finishes retain the five house identities; the two brick homes retain exterior masonry and correctly distinguish concrete piers/ring beams from brick. Interior wall faces, partition ends and ceilings receive a quieter skim finish. Existing door and window openings remain clear.

Ten homes receive intact painted sheet roofs; Ochre Collapsed Fence and The Old Brick retain older rusty iron. Roof ribs are modeled at the photographed pitch, with bent sheet ridge flashings. Drainage has an actual open semicircular channel, retaining the existing brackets and downpipes. The four modular homes now have outward-facing end closures fitted to the roof height at the wall. The original gables used one face direction at both ends and left a gap below the roof overhang.

Natural photographed timber replaces peeling black paint on furniture. Painted exterior joinery has subdued wood grain beneath opaque paint. Bevels stay within original part bounds; cabinet drawers gain recessed fields, rails, stiles and curved metal pulls. Merging immediate static parts removes 792 furnishing draw submissions while preserving each drawer's moving parent, grip envelope, collision and interaction ID. Merged furniture retains the source visibility range. Original nodes remain available to existing gameplay code.

The new geometry contracts found a real mixed-topology failure: appending indexed primitive meshes and non-indexed generated meshes could silently omit drawer handles. Inputs are now expanded consistently before merging. Tests check retained triangle counts and movement with the operable parent. They also exposed inward-facing branch triangles, corrected without changing tree placement or silhouettes.

## Visual evidence

Godot 4.7.2 Compatibility/OpenGL, Windows, NVIDIA RTX 4080 SUPER / driver 610.60, 1280 × 720. Each house has matched front, rear, side, roof, bedroom, table and cabinet views. A bathroom view and six world views bring the total to 91 cameras. Both night and neutral inspection lighting were captured before and after: 364 comparison frames. The cabinet camera for South White Yard stands in the rear aisle so the bathroom partition does not block it.

| Review group | Shipped night | Neutral inspection |
| --- | --- | --- |
| Fronts | [Comparison](production-assets/pass-02/night-houses.png) | [Comparison](production-assets/pass-02/day-houses.png) |
| Sides | [Comparison](production-assets/pass-02/night-sides.png) | [Comparison](production-assets/pass-02/day-sides.png) |
| Rears | [Comparison](production-assets/pass-02/night-rears.png) | [Comparison](production-assets/pass-02/day-rears.png) |
| Roofs | [Comparison](production-assets/pass-02/night-roofs.png) | [Comparison](production-assets/pass-02/day-roofs.png) |
| Bedrooms and bathroom | [Comparison](production-assets/pass-02/night-rooms.png) | [Comparison](production-assets/pass-02/day-rooms.png) |
| Tables and chairs | [Comparison](production-assets/pass-02/night-furniture.png) | [Comparison](production-assets/pass-02/day-furniture.png) |
| Cabinets | [Comparison](production-assets/pass-02/night-joinery.png) | [Comparison](production-assets/pass-02/day-joinery.png) |
| World context | [Comparison](production-assets/pass-02/night-world.png) | [Comparison](production-assets/pass-02/day-world.png) |

[Camera manifests, sixteen sheets and all frame hashes](production-assets/pass-02/review-index.json) accompany twenty-two selected original PNGs. Raw full-resolution captures remain in local `receipts/overhaul/p02-{before,after}-{night,day}/`. Sheets only resize and arrange the engine captures. Day lighting is a diagnostic override; production remains moonlit. Cloud phase varies. Capture manifests identify the base revision; [tested source hashes](production-assets/pass-02/tested-files.json) bind working-tree changes to the checkpoint.

## Materials and reference

Three new CC0 Poly Haven sets supply twelve unmodified 2K maps, all with mipmapped 3D imports. [The source receipt](../assets/materials/architecture/receipt.json) records exact bytes, provider MD5, SHA-256, authors and physical dimensions.

| Set | Author | Tile | Use |
| --- | --- | --- | --- |
| [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall) | Amal Kumar | 2 m | Residential render and skim |
| [Factory Wall](https://polyhaven.com/a/factory_wall) | Rob Tuytel | 3 m | Painted trapezoidal metal, seven modeled rib pitches per tile |
| [Wood Table 001](https://polyhaven.com/a/wood_table_001) | Dimitrios Savva, photography; Rico Cilliers, processing | 1.5 m | Furniture timber and grain beneath painted joinery |

Window construction references include the [National Park Service window sections](https://www.nps.gov/orgs/1739/upload/preservation-brief-09-wood-windows.pdf), which distinguish sills, rails, stiles, glazing and putty. This is a construction-detail reference; no specific geographic origin for Crossroads is asserted.

## Validation and cost

[Fourteen recorded checks](production-assets/pass-02/validation.json) pass: static package audit, both texture-pack verifications, 61 script parses, headless import, graphical editor import, 39-scene library, startup, sky, geometry, ledger, persistence, monster and full headless traversal/extraction. Geometry tests inspect 10,440 triangles plus bounds and merging behavior; level checks inspect actual visible plaster/roof surfaces and both sides of the new gables. The 504 m continuous route, all residence traversal, drawers and benchmark doors retain their passing acceptance checks. Thirty level scripts, including every monster and gameplay script, match the baseline after newline normalization.

At arrival, draw calls fall from 16,153 to 14,942 (7.5%). Submitted primitives increase from 10,071,165 to 11,016,301 (9.4%) as bevels and ribs add shape. Three consecutive baseline/current timing pairs each contain 180 art-only frames after 30 warm-up frames, with VSync disabled, frozen player/mission processing and live environment animation. The median of the per-run medians is **18.278 → 16.852 ms**; the median of the per-run 95th percentiles is **19.852 → 18.334 ms**. These are separate art samples, not gameplay FPS or pooled percentiles.

An earlier candidate, before the furniture visibility correction, had a slower full-review sample at **23.065 / 25.062 ms** median/p95. Its unedited manifest is retained under [timing diagnostics](production-assets/pass-02/timing/diagnostic-after-full.json), alongside all six repeated-sample manifests and logs. Session timing varies; draw-call reduction alone does not establish representative gameplay performance.

This is local Windows evidence. No new remote CI result, listening acceptance, standalone export, unaided mission or owner art sign-off is claimed. The optional audio pack is absent. Public buildings, vehicles, remaining sanitary/kitchen/small props, fuller vegetation, terrain transitions and broader performance work remain open.

## Reproduce

```powershell
python tools/acquire_crossroads_materials.py --pack architecture --output assets/materials/architecture --verify
python tests/audit_environment.py
& tools/Validate-ProductionAssets.ps1 -GodotExe $env:GODOT_EXE -Gates import,parse,geometry,ledger,progress,threat,physics,library,startup,sky,editor -ReceiptName final-pass-02
& tools/Review-ProductionAssets.ps1 -Stage p02-after-night -Architecture -Measure -GodotExe $env:GODOT_EXE
& tools/Review-ProductionAssets.ps1 -Stage p02-after-day -Architecture -InspectionDay -GodotExe $env:GODOT_EXE
& tools/Build-ProductionReview.ps1 -Version pass-02 -BeforePrefix p02-before -AfterPrefix p02-after -ExpectedViews 91 -BaselineRevision fe7e651348e46783836959ee879532cad4cb5fa6
python tools/collect_production_evidence.py --checkpoint pass-02 --verify
```

Before captures use an isolated archive of the baseline with the current capture instrument copied into it. `-ProjectRoot` selects that archive; screenshots and logs remain under this workspace. The comparison builder rejects unmatched camera coordinates or targets. Timing repeats use `ASHFALL_REVIEW_FILTER=01-arrival`, `-Measure`, and stages `p02-timing-{before,after}-{1,2,3}`; full captures use an empty filter. Profiles are isolated and the monster is disabled only inside the review process.
