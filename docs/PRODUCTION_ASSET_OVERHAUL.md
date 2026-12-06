# Production Asset Overhaul

Active production work. Pass 01 is a validated surface and foliage checkpoint, not completion of the overhaul or release approval. The monster, mission, inventory, persistence, interaction IDs, movement and existing collision geometry are preserved.

## Visual baseline and review

Baseline: `58a91448a1faf18265ee9d6bd593dd3c9b3f8106`. Godot 4.7.2, Compatibility/OpenGL, Windows, NVIDIA GeForce RTX 4080 SUPER, driver 610.60, 1280 × 720. The same 23 camera positions and targets cover all twelve residence fronts, five representative interiors, arrival, a vehicle, woodland, verge, village services and countryside. Each was rendered in production night lighting and separate neutral inspection lighting, before and after: 92 frames total.

The original full-resolution frames remain in ignored `receipts/overhaul/{before,after}-{night,day}/`. Committed evidence includes four labelled contact sheets, ten original full-resolution PNGs, camera manifests and all 92 frame hashes in [the review archive](production-assets/pass-01/review-index.json). These are engine renders; the sheets only resize and arrange them. Day inspection is a diagnostic override, not a change to the shipped night setting. Animated cloud phase can differ between captures.

| Comparison | Evidence |
| --- | --- |
| Twelve residence fronts, night | [Before / after](production-assets/pass-01/night-houses.png) |
| Twelve residence fronts, inspection light | [Before / after](production-assets/pass-01/day-houses.png) |
| Interiors, vegetation, props, terrain and street, night | [Before / after](production-assets/pass-01/night-world.png) |
| Interiors, vegetation, props, terrain and street, inspection light | [Before / after](production-assets/pass-01/day-world.png) |

## Audit and current state

| Workstream | Baseline finding | Pass 01 | Remaining requirement |
| --- | --- | --- | --- |
| Architecture | Repeated heavily distressed wall finishes, thin eaves, simple porch assemblies, uniform house silhouettes | All twelve fronts audited; existing drainage and openings retained | Review sides, backs, roofs and joints; replace unsuitable wall/roof finishes; improve construction detail across houses and public buildings |
| Vegetation | Sparse crowns, angular foreground shrubs, smooth woodland floor, procedural striped bark | Curved leaves with restrained veins and wind; separate photographic bark; matching LOD branch layouts; cached crown meshes; close shrub tier and clustered woodland groundcover | Species-specific trunks and fuller pines, hedges, ferns and orchard review; further density and silhouette work |
| Materials | Concrete used as asphalt; peeling paint across whole floors; flat green ground substitute | Four new complete photographic sets; actual asphalt, worn floorboards, leafy ground and bark; physical tile scales; OpenGL normals and explicit 3D mipmaps | Cleaner residential plaster, varied intact roofs, true gravel, localized wear and mapping review |
| Props | Flat-cylinder tyres, mottled vehicle camouflage, coarse silhouettes and simple small objects | Rounded tyre sidewalls; quieter lacquer variation and roughness | Vehicle body/cabin refit, believable tread, furniture edges, sanitary/kitchen fixtures and household props |
| Lighting | Strong flashlight shadow bands across rear walls and ceilings | Isolated directional and flashlight shadows in diagnostic renders; corrected flashlight bias with shadows retained | Inspect all rooms, contact shadows, grazing angles and practical fixtures; remaining ceiling repetition/lighting review |
| Terrain | Broad smooth green patches; orange approaches; no convincing flattened vegetation | Photographic low cover blended with soil, new woodland grass clusters and less orange route tint; height and collision retained | More convincing route/soil transitions, edge breakup, gravel and dense cover without obscuring routes |
| Interiors | Painted flaking timber as flooring; repetitive wall distress, sparse furnishings | Worn floorboards in eight original residences; original modular concrete retained; reduced flashlight bands | Full room-by-room furniture, wall, bathroom, kitchen, textile and personal-prop pass |
| Preservation and validation | Prior README left current visual/Windows gates open | Ledger, persistence, monster, traversal, extraction, scene-library, startup, sky and Windows imports exercised | Repeat affected checks for later passes; continuous unaided mission, audio review, export and owner art acceptance remain separate open gates |

The first material import used Godot's 2D defaults and produced ground shimmer. The committed imports explicitly generate mipmaps, use 3D compression and identify normal maps. The acquisition tool now handles the provider's map-label variants, verifies exact provider MD5 plus recorded SHA-256, and copies staged files into directories inheriting workspace permissions on Windows.

The initial shrub LOD implementation exposed a dummy-renderer MultiMesh duplication error. Both tiers now allocate their own buffers explicitly. The existing graphics-setting test assumed a 42 m near tier while the actual authored tier was already 36 m on the baseline. It now checks half-distance scaling, continuity and restoration against the authored ranges; runtime settings behavior was not changed. The dry-road glare guard remains enforced: no roughness texture or specular reflection on the asphalt.

## Source stewardship

All new photographs are unmodified Poly Haven 2K maps under CC0. [The acquisition receipt](../assets/materials/production/receipt.json) records authors, measured dimensions, source URLs, provider MD5, SHA-256 and exact byte lengths for all sixteen maps. Its `candidate` status describes the acquisition stage; this report records the subsequent use and validation. No runtime network access is added.

| Source | Author | Physical tile | Applied use |
| --- | --- | --- | --- |
| [Bark Brown 02](https://polyhaven.com/a/bark_brown_02) | Rob Tuytel | 1 m | Tree trunks, structural branches and root flares |
| [Clean Asphalt](https://polyhaven.com/a/clean_asphalt) | Dimitrios Savva | 2.1 m | Main road, dry matte response |
| [Leafy Grass](https://polyhaven.com/a/leafy_grass) | Charlotte Baglioni | 2 m | Flattened ground vegetation, blended with retained earth maps |
| [Wood Floor Worn](https://polyhaven.com/a/wood_floor_worn) | Dimitrios Savva | 2 m | Original-house floors, subdued saturation and grain-aligned normal mapping |

## Validation evidence

See [the validation summary](production-assets/pass-01/validation.json) and [tested runtime file hashes](production-assets/pass-01/tested-files.json). Logs are retained beside that summary. Runtime hashes bind the receipts to the implementation even though the captures were made in the working tree before its checkpoint commit. Capture manifests' `revision` field identifies the base revision, not a claim that uncommitted work was already present in that commit.

Archived logs normalize trailing whitespace only; raw engine output remains under local `receipts/overhaul/`.

Passed checks include the static package audit; 58 GDScript parse checks; headless and graphical editor imports; all 39 reusable scenes; rendered startup and sky; 1,732 ledger assertions; 103 persistent-condition assertions; 54 monster assertions; and the full headless traversal/extraction suite, including the continuous 504 m road round trip. The final foliage simplification is followed by fresh physics, library and rendered-startup checks. Thirty-one level scripts, including all monster and gameplay scripts, match the baseline after newline normalization. Audio recordings are absent (`clips=0`); no listening acceptance is claimed. This is local Windows evidence, not a new GitHub Actions result.

The graphical editor log contains one warning identifying and ignoring the isolated baseline project under local receipts. It is a review-workspace artifact, not a game resource failure; the original warning is retained in the log. Receipts now have a local `.gdignore` to prevent future editor scanning. No script, resource or renderer errors occur in the passing receipts. CI now verifies the new texture checksums offline and includes the capture script in its parse checks; that workflow change has not yet run remotely.

Performance is measured separately from functional acceptance. A 180-frame arrival sample uses disabled VSync, live environment animation, and frozen player/mission processing, with 30 warm-up frames. It is an art-render sample, not gameplay FPS or a general hardware guarantee. The untouched baseline was imported in an isolated local archive for the comparison. The first foliage candidate increased cost; distant leaf triangles and subpixel twigs were simplified before the final capture. Exact measurements and limitations are recorded in the summary and README graph. Further draw-call and frame-time optimization remains open.

## Reproduce

From the project root in PowerShell, with the project-pinned Godot executable:

```powershell
python tools/acquire_crossroads_materials.py --output assets/materials/production --verify
python tests/audit_environment.py
& tools/Validate-ProductionAssets.ps1 -GodotExe $env:GODOT_EXE
& tools/Review-ProductionAssets.ps1 -Stage after-night -Measure -GodotExe $env:GODOT_EXE
& tools/Review-ProductionAssets.ps1 -Stage after-day -InspectionDay -GodotExe $env:GODOT_EXE
```

`tests/capture_production_assets.gd` isolates profiles and disables the monster only inside the capture process. It duplicates the actual player flashlight configuration; shadow-isolation environment overrides are explicitly recorded in the manifest. `tools/Build-ProductionReview.ps1` builds comparison sheets once the corresponding before/after folders exist and rejects unmatched cameras. It does not change the source captures.

## Next production gates

1. Improve the architectural assemblies and wall/roof material choices across all five house designs and public buildings; inspect front, rear, sides, eaves, seams and entry clearance.
2. Replace the remaining visibly primitive vehicle, furniture, sanitary, kitchen and small-prop shapes; preserve collision envelopes and interaction IDs.
3. Complete species/understory work, terrain transitions and interior dressing. Review light response at flashlight distance and at grazing angles.
4. Reduce the existing very high draw-call count and measure representative streets, rooms and woodland during actual gameplay; keep performance costs visible.
5. Capture each later pass, update these requirements and the README graphs, run affected Godot checks, and commit validated changes to main. Complete the overarching goal only after every named art workstream has its own strong implementation and visual evidence.
