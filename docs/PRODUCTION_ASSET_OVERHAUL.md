# Production Asset Overhaul

The current build uses the **v0.3.0-playtest.1** intro and launcher. The full overhaul remains active.

## Woodland floor and understory

Pass 09 refits the ferns and roadside sedges and adds leaf litter beneath the existing tree stands. Godot matched all 201 tree transforms and 64 plant placement groups. The ferns and sedges together use 64 mesh batches, down from 145. [Woodland report](PRODUCTION_ASSET_PASS_09.md)

## Parked vehicle bodies

Pass 08 fits distinct body profiles to Crossroads' saloons, hatchbacks and van. It also refits the farm tractor and workshop flatbed. Godot matched all seven placements, 28 wheel centres and seven original collision shapes. The geometry, startup, hillside walk and extraction checks passed. [Vehicle report](PRODUCTION_ASSET_PASS_08.md)

## Gravel and route margins

Pass 07 brings measured gravel textures and softer margins to back tracks, home approaches, road shoulders and five service aprons. The comparison matched all 28 route meshes and twelve collision sources. The rendered blend probe, Blue Sill loop and extraction check passed. [Gravel report](PRODUCTION_ASSET_PASS_07.md)

## Kitchen and washroom fittings

Pass 06 fits all six kitchen homes with recessed sinks, tiled splashbacks and reworked ranges. It refits the existing South White Yard bathroom and adds unpowered ceiling fittings to all twelve homes. The six new kitchen aisles passed player-controller round trips, and all 712 original residential collision shapes matched the baseline. [Residential fittings report](PRODUCTION_ASSET_PASS_06.md)

## Foliage geometry and walking timings

Pass 05 shares grass meshes and reduces distant blade triangles. The 22 indexed source meshes use about 53% fewer stored vertices while retaining their triangle data. The store walk recorded an 11% lower median frame time on the test machine. South Road and woodland median changes were small. Startup, twelve home approaches, extraction and the monster checks passed. [Foliage report](PRODUCTION_ASSET_PASS_05.md)

## Public building refit

Seven Crossroads locations now have fitted roofs, drainage and materials specific to their use. The Windows collision comparison matched all 203 shapes across the public-building scope. Godot passed normal startup, traversal, safehouse recovery and the continuous extraction route. Final comparison images are on hold. [Pass 04 report](PRODUCTION_ASSET_PASS_04.md) · [Validation summary](production-assets/pass-04/validation.json)

The hillside pass graded South Road around Blue Sill and gives East Back Track a return view over the village. The same Crossroads scene and all twelve homes remain playable. [Hillside playtest](CROSSROADS_HILLSIDE_PLAYTEST.md)

Pass 03 refitted tyres, rims, paint and cabins across the parked vehicles and added the versioned welcome screen. Pass 02 covers all twelve residential shells and four corrected modular gables. [Playtest and vehicles](PRODUCTION_ASSET_PASS_03.md) · [Residential architecture](PRODUCTION_ASSET_PASS_02.md)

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

| Workstream | Baseline finding | Work through pass 07 | Remaining requirement |
| --- | --- | --- | --- |
| Architecture | Repeated heavily distressed wall finishes, thin eaves, simple porch assemblies, uniform house silhouettes | Twelve residential refits and seven public shells with fitted glazing, roof panels, drainage and distinct finishes | Remaining house junctions, service shelters and final public-building art review |
| Vegetation | Sparse crowns, angular foreground shrubs, smooth woodland floor, procedural striped bark | Curved leaves, photographic bark, woodland cover and quieter distant grass. Indexed crowns and shared grass mesh resources | Species-specific trunks and fuller pines, hedges, ferns and orchard review |
| Materials | Concrete used as asphalt; peeling paint across whole floors; flat green ground substitute | Fourteen photographic sets and 56 maps, including public materials and two gravel surfaces at photographed scale | Remaining prop finishes and localized wear |
| Props | Flat-cylinder tyres, mottled vehicle camouflage, coarse silhouettes and simple small objects | Vehicle wheel and cabin details, bevelled joinery, six fitted ranges and sinks, shaped ceramic bowls and two refitted sanitary fixtures | Vehicle body silhouettes, other sanitary fittings and household props |
| Lighting | Strong flashlight shadow bands across rear walls and ceilings | Corrected flashlight shadow bias and fitted unpowered residential pendants | Additional light response and grazing-angle review |
| Terrain | Broad smooth green patches; orange approaches; flat home approaches | Photographic groundcover, graded Blue Sill loop and gravel that tapers into the soil along 23 route surfaces | Wider field and woodland transitions, erosion detail and denser cover |
| Interiors | Painted flaking timber as flooring; repetitive wall distress, sparse furnishings | Meter-scale floorboards and finish materials, six complete kitchen fitting sets and the tiled South White Yard bathroom | Other bathroom layouts, room-by-room textiles and personal belongings |
| Preservation and validation | Prior README left current visual/Windows gates open | 65 script parses, residential and public collision comparisons, kitchen traversal, persistence, monster, extraction, startup and sky checks | Full-expedition performance, unaided mission, audio, export and owner acceptance |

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

1. Review remaining house junctions, service shelters, fittings and household architectural variation.
2. Review furniture, sanitary fittings, kitchens and small props at player eye height. Preserve collision envelopes and interaction IDs as the fittings change.
3. Complete species/understory work, terrain transitions and interior dressing. Review light response at flashlight distance and at grazing angles.
4. Reduce the high draw-call count on South Road and extend the walking measurements to full expeditions and other hardware.
5. Update these requirements and the README graphs, run affected Godot checks, and commit verified changes to main. Resume visual comparisons when requested.
