# Production Asset Overhaul

Current work is wrapped for **v0.3.0-playtest.1** at the owner's request. Three validated checkpoints cover surfaces, foliage, residential finishes/joinery and the current vehicle refit. The full overhaul remains unfinished. The monster, mission, inventory, persistence, interaction IDs, movement and existing collision geometry are preserved.

## Latest checkpoint: versioned intro and vehicle playtest

[Pass 03](PRODUCTION_ASSET_PASS_03.md) adds shaped tyres/treads, vented steel wheels, quieter vehicle paint, door seams and visible modeled cabins across the five enclosed vehicles. The versioned introduction presents the mission, controls and changes, then waits for **Enter Crossroads**. Vehicle silhouettes remain a playtest candidate and still need substantial art work. Downloaded external model candidates are excluded.

The latest matched review covers 37 views in both night and neutral inspection lighting, before and after: 148 frames and fourteen comparison sheets, plus the rendered introduction. See [the review index](production-assets/pass-03/review-index.json), [Windows validation](production-assets/pass-03/validation.json) and [tested files](production-assets/pass-03/tested-files.json).

[Pass 02](PRODUCTION_ASSET_PASS_02.md) retains all twelve residential wall/roof/joinery refits, four corrected modular gable assemblies, 364 matched frames and sixteen comparison sheets. Both earlier archives below remain historical evidence. Public architecture, further vehicles/props, vegetation, terrain and lighting acceptance remain open for the full overhaul.

## Pass 01 baseline and review

Baseline: `58a91448a1faf18265ee9d6bd593dd3c9b3f8106`. Godot 4.7.2, Compatibility/OpenGL, Windows, NVIDIA GeForce RTX 4080 SUPER, driver 610.60, 1280 × 720. The same 23 camera positions and targets cover all twelve residence fronts, five representative interiors, arrival, a vehicle, woodland, verge, village services and countryside. Each was rendered in production night lighting and separate neutral inspection lighting, before and after: 92 frames total.

The original full-resolution frames remain in ignored `receipts/overhaul/{before,after}-{night,day}/`. Committed evidence includes four labelled contact sheets, ten original full-resolution PNGs, camera manifests and all 92 frame hashes in [the review archive](production-assets/pass-01/review-index.json). These are engine renders; the sheets only resize and arrange them. Day inspection is a diagnostic override, not a change to the shipped night setting. Animated cloud phase can differ between captures.

| Comparison | Evidence |
| --- | --- |
| Twelve residence fronts, night | [Before / after](production-assets/pass-01/night-houses.png) |
| Twelve residence fronts, inspection light | [Before / after](production-assets/pass-01/day-houses.png) |
| Interiors, vegetation, props, terrain and street, night | [Before / after](production-assets/pass-01/night-world.png) |
| Interiors, vegetation, props, terrain and street, inspection light | [Before / after](production-assets/pass-01/day-world.png) |

## Audit and current state

| Workstream | Baseline finding | Validated work through pass 02 | Remaining requirement |
| --- | --- | --- | --- |
| Architecture | Repeated heavily distressed wall finishes, thin eaves, simple porch assemblies, uniform house silhouettes | Twelve homes reviewed from fronts, sides, rears and above; cleaner wall finishes, ribbed roofs, bent flashings, open gutters and closed modular gables | Public buildings, further junction/fitting detail and household architectural identity |
| Vegetation | Sparse crowns, angular foreground shrubs, smooth woodland floor, procedural striped bark | Curved leaves with restrained veins and wind; photographic bark with corrected outward winding; matching LOD scaffolds; cached crowns, close shrubs and woodland cover | Species-specific trunks and fuller pines, hedges, ferns and orchard review; further density and silhouette work |
| Materials | Concrete used as asphalt; peeling paint across whole floors; flat green ground substitute | Seven new complete photographic sets / 28 maps; asphalt, floorboards, leafy ground, bark, plaster, intact metal and furniture timber; physical scales and explicit 3D mipmaps | True gravel, remaining props and public-building materials; more localized wear and mapping review |
| Props | Flat-cylinder tyres, mottled vehicle camouflage, coarse silhouettes and simple small objects | Rounded tyre sidewalls, quieter lacquer variation, bevelled residential joinery, framed drawer fronts and curved pulls | Vehicle body/cabin refit, believable tread, sanitary/kitchen fixtures and household props |
| Lighting | Strong flashlight shadow bands across rear walls and ceilings | Corrected flashlight bias with shadows retained; bedroom, furniture and cabinet views across twelve homes plus benchmark bathroom reviewed in both light modes | Other room angles, practical fixtures, contact shadows and grazing-angle review |
| Terrain | Broad smooth green patches; orange approaches; no convincing flattened vegetation | Photographic low cover blended with soil, new woodland grass clusters and less orange route tint; height and collision retained | More convincing route/soil transitions, edge breakup, gravel and dense cover without obscuring routes |
| Interiors | Painted flaking timber as flooring; repetitive wall distress, sparse furnishings | Floorboards in eight original residences; original modular concrete retained; clean plaster, natural timber and painted trim across all twelve homes; 792 static furnishing draws merged | Full room-by-room bathroom, kitchen, textile and personal-prop pass; additional furnishings |
| Preservation and validation | Prior README left current visual/Windows gates open | Fourteen local checks, 61 script parses, geometry contracts, ledger, persistence, monster, traversal, extraction, library, startup, sky and Windows imports exercised | Repeat affected checks for later passes; broader gameplay performance, unaided mission, audio, export and owner acceptance remain separate open gates |

The first material import used Godot's 2D defaults and produced ground shimmer. The committed imports explicitly generate mipmaps, use 3D compression and identify normal maps. The acquisition tool now handles the provider's map-label variants, verifies exact provider MD5 plus recorded SHA-256, and copies staged files into directories inheriting workspace permissions on Windows.

The initial shrub LOD implementation exposed a dummy-renderer MultiMesh duplication error. Both tiers now allocate their own buffers explicitly. The existing graphics-setting test assumed a 42 m near tier while the actual authored tier was already 36 m on the baseline. It now checks half-distance scaling, continuity and restoration against the authored ranges; runtime settings behavior was not changed. The dry-road glare guard remains enforced: no roughness texture or specular reflection on the asphalt.

## Pass 01 source stewardship

All new photographs are unmodified Poly Haven 2K maps under CC0. [The acquisition receipt](../assets/materials/production/receipt.json) records authors, measured dimensions, source URLs, provider MD5, SHA-256 and exact byte lengths for all sixteen maps. Its `candidate` status describes the acquisition stage; this report records the subsequent use and validation. No runtime network access is added.

| Source | Author | Physical tile | Applied use |
| --- | --- | --- | --- |
| [Bark Brown 02](https://polyhaven.com/a/bark_brown_02) | Rob Tuytel | 1 m | Tree trunks, structural branches and root flares |
| [Clean Asphalt](https://polyhaven.com/a/clean_asphalt) | Dimitrios Savva | 2.1 m | Main road, dry matte response |
| [Leafy Grass](https://polyhaven.com/a/leafy_grass) | Charlotte Baglioni | 2 m | Flattened ground vegetation, blended with retained earth maps |
| [Wood Floor Worn](https://polyhaven.com/a/wood_floor_worn) | Dimitrios Savva | 2 m | Original-house floors, subdued saturation and grain-aligned normal mapping |

## Pass 01 validation evidence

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

1. Refit public architecture and review remaining house junctions, entry assemblies, fittings and architectural variation. Pass 02 covers the residential wall/roof/joinery refit and matched front, rear, side and roof views.
2. Replace the remaining visibly primitive vehicle, furniture, sanitary, kitchen and small-prop shapes; preserve collision envelopes and interaction IDs.
3. Complete species/understory work, terrain transitions and interior dressing. Review light response at flashlight distance and at grazing angles.
4. Reduce the existing very high draw-call count and measure representative streets, rooms and woodland during actual gameplay; keep performance costs visible.
5. Capture each later pass, update these requirements and the README graphs, run affected Godot checks, and commit validated changes to main. Complete the overarching goal only after every named art workstream has its own strong implementation and visual evidence.
