> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads — Phase 1 art quality and research standard

## December 6 production update

The historical December 5 inventory below is retained as the baseline. [Production Asset Overhaul pass 01](PRODUCTION_ASSET_OVERHAUL.md) now ships four newly acquired CC0 photographic sets, including actual asphalt and bark; its checksum receipt, matched Windows renders, measured art-frame sample and Godot validation are linked there. Those two source-acquisition debts have progressed. Full material, silhouette, architecture, prop, interior and performance acceptance remains open; the older statements that no new textures were acquired describe the earlier pass only.

Owner directive: no shortcuts, detailed decoration, real textures and real research. Treat existing content as a candidate, not finished art. No expansion during the completion hold.

## Research basis — reviewed December 5, 2026

- Historic England, [Farm Buildings and Traditional Farmsteads](https://historicengland.org.uk/advice/caring-for-heritage/rural-heritage/farm-buildings/) and [Farmsteads Character](https://historicengland.org.uk/research/current/discover-and-understand/rural-heritage/farmsteads-character/): use varied working yards, building scale, purposeful outbuildings and relationships to the settlement and landscape. These are general rural design references from England, not evidence that Ashfall is set in England. Crossroads remains fictional; research specific regional building forms before finalizing a regional identity.
- [Building for a Healthy Life (2026)](https://www.gov.uk/government/publications/building-for-a-healthy-life/building-for-a-healthy-life-2026-edition-html): street/block form, plot boundaries, planting and land uses together shape local character. Apply connected approaches, coherent property boundaries and everyday uses rather than random rubble scatter.
- Godot [StandardMaterial3D and ORMMaterial3D](https://docs.godotengine.org/en/4.6/tutorials/3d/standard_material_3d.html): use appropriate normal-map convention (OpenGL), roughness, metallic and occlusion, with physically reasonable texture scale. Normal maps do not replace silhouettes or collision geometry.
- [Poly Haven asset license](https://polyhaven.com/license) and [ambientCG license](https://docs.ambientcg.com/license/): assets are released under CC0. Keep source, author, license, dimensions, map type and content checksum for actual acquired files even where credit is optional. Reference photos remain reference only unless separately licensed for redistribution.

## Applied photographic PBR materials

Repository assets/materials/sources.json already records authors, source URLs, CC0 licenses, 2K maps, dimensions and MD5 values. This pass reuses the existing files rather than claiming a new download. No shared source texture files are edited.

| Surface | Existing photo source | Physical tile | Use |
| --- | --- | --- | --- |
| Community hall plaster | [Grey Plaster](https://polyhaven.com/a/grey_plaster) | 1 m | Mild relief, restrained AO, full albedo/normal/roughness/AO |
| Commercial masonry | [Rough Plaster Brick 02](https://polyhaven.com/a/rough_plaster_brick_02) | 1.5 m | Full maps, toned-down relief and world-aligned scale |
| Corrugated roof sheets | [Rusty Corrugated Iron](https://polyhaven.com/a/rusty_corrugated_iron) | 2 m | Full maps, local projection, low specular; still visibly oxidized and only an interim material for intact civic roofs |
| Slabs, public paths and runoff | [Concrete Floor Worn 001](https://polyhaven.com/a/concrete_floor_worn_001) | 3 m | Reuse shared complete maps; modest normal/AO, specular disabled for dry concrete |

No global lighting changes. Existing asphalt glare guard remains. The new regression checks inspect eight actual runtime material assignments including all four map references and physical scale.

## Remaining material and asset debt — do not close by tinting

| Item | Candidate research | Required work |
| --- | --- | --- |
| Main asphalt | [Asphalt 02](https://polyhaven.com/a/asphalt_02) | Obtain actual source maps and checksum; current road uses concrete, not genuine asphalt. Evaluate dry matte finish at grazing sun angle. |
| Tree bark | [Bark Brown 02](https://polyhaven.com/a/bark_brown_02) | Obtain source maps and inspect species suitability; current procedural bark is not final. Model branches, roots, bark scale and leaf silhouettes. |
| Cleaner painted walls | [Painted Plaster Wall](https://polyhaven.com/a/painted_plaster_wall) | Compare against existing heavily worn plaster. Maintain distinct residential colors, not universal decay. |
| Civic roofs and painted sheet metal | Source selection outstanding | Replace excessively oxidized surfaces where inappropriate; real ribs, seams, flashings, gutters and fasteners. |
| Gravel paths | Source selection outstanding | Replace forest-floor texture on commercial gravel approaches with true compacted gravel/soil, validate transitions. |
| Cars and tractors | Source research and model review outstanding | Wheel arches, proper silhouettes, UVs, believable glass/cabin, tread/contact, localized paint wear. Existing models remain procedural. |
| Household interiors | Reference room survey outstanding | Complete bathroom, doors, sanitary fixtures, kitchens, furniture textiles and believable personal possessions. |
| Audio | Recordings and license review outstanding | Distinct source sounds, indoor/outdoor mix, footsteps and spatial playback. |

Candidate links above were checked for availability, not downloaded/imported in this cycle. Do not represent their textures as shipped.

## Acceptance checklist (per asset, per building, per location)

- [ ] Real reference sources with object purpose, measured or plausible scale and a consistent era; no unsupported locale claims.
- [ ] Silhouette and construction detail hold up from front, side, rear and eye-height; inspect roofs, wall joints and windows.
- [ ] Real appropriately licensed textures with traceable provenance and correct physical mapping; inspect UVs, seams, repetition, relief, roughness and material response.
- [ ] Decorate for a believable former use: entrances, furniture, utensils, storage, wiring, trim, garden tools and practical yard connections; empty spaces intentional.
- [ ] Place wear selectively where use and weather justify it. No indiscriminate damage, barren ground, neon grass or reflective asphalt.
- [ ] Ground geometry; correct collision, unobstructed approaches, functional interactions and indoor/outdoor transitions; do not introduce loot or mission changes unintentionally.
- [ ] Inspect actual Godot rendered close-ups and continuous Windows walkthrough, not reference imagery or procedural counts alone.
- [ ] Record performance, frame times, draw calls, memory and full CI on the exact reviewed revision. No acceptance if diagnostics fail.

No new binary texture acquisitions, photorealistic asset claim, render approval, phase completion or public release is claimed by this material pass.
