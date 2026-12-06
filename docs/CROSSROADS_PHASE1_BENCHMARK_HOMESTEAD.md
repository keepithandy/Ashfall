# SouthWhiteYard — isolated Phase 1 benchmark

Owner selected a single property plus a reusable grass prop and less cartoon-like foliage. This is an internal playtest candidate, not final art approval.

## Research and design

- University of Minnesota Extension, [Forage grasses for pasture and hay](https://extension.umn.edu/agriculture/crop-production/forages/forage-grasses-for-pasture-and-hay): distinguish fine leaf blades, bunching and non-showy seedheads. Use narrow curved blades, roots clustered at ground level and restrained seed spikes; not broad glowing ribbons.
- Woodland Trust, [Tree identification](https://www.woodlandtrust.org.uk/trees-woods-and-wildlife/british-trees/how-to-identify-trees) and [Scots pine](https://www.woodlandtrust.org.uk/trees-woods-and-wildlife/british-trees/a-z-of-british-trees/scots-pine): crowns, bark, branching, needles and leaves are separate morphological cues. Use individual branches and foliage sprays rather than closed opaque balls. These are morphology references, not a declaration of Crossroads' geographic location.
- [Poly Haven Bark Brown 02](https://polyhaven.com/a/bark_brown_02) and [Clean Asphalt](https://polyhaven.com/a/clean_asphalt) are verified CC0 candidate sources. They are NOT imported in this pass. Existing credited photographic grey plaster, corrugated iron, concrete and wood maps are reused; provenance stays in sources.json. Grass, leaves and seeds are original procedural geometry/color, not newly scanned botanical textures.

## Authored changes

- Shared standalone GrassClump PackedScene with four selectable variants (short verge, meadow, fence edge and seed heads); 3–9 mm blades, deterministic folded/tapering strips, restrained colors, low detail variant and tip-only wind. Reusable in other levels, but only Crossroads placement systems changed. Main meadow, local nature and distant grass use the shared library. 13,600 meadow placement attempts including 1,800 benchmark-specific attempts; actual counts depend on exclusion and density.
- Replace solid crown lobes with tapered woody branches, foliage fans and needle geometry; reduced saturated leaf color and removed backlighting. Separate distant mesh budgets; keep existing trunk collision and nature exclusion. Existing procedural bark and final species-specific leaf texture/art remain open.
- SouthWhiteYard only: correct inverted roof slopes, apply existing full PBR corrugated material, add fascia/gutter/downpipes, flashing and plinth; restore panes in the four window assemblies, add exterior casings and drip sills. Front and rear door leaves are physically propped open, not interactive. Add washstand, ceramic bowl, soap, towel, mirror, kitchen cupboard, utensils, runner and coat pegs. Move the existing south saloon into the lot with terrain-following concrete wheel tracks. Add a small planter and doormat. No additional residential buildings, loot, missions, save or threat changes.
- Added regression checks for four grass tiers, actual shared variants, benchmark roofs/windows/finish pieces, and vehicle location. Existing acceptance remains mandatory.

## Acceptance hold

Do not copy the benchmark to other houses before inspecting the actual Windows render at ground height. Verify foliage tone/density/silhouette, grass coverage and animation, roof/gable connections, door and room navigation, parked vehicle contact, texture scale, performance and all automated gates. The updated geometry is not a final scanned foliage asset; real photographic bark/asphalt and regional architecture research still require acquisition and integration. Bathroom and functioning door interaction, detailed vehicle cabin, distinct recorded ambience and full Phase 1 acceptance remain open.

## Distance detail policy

Local woodland and orchard crowns use distinct near and distance meshes with a shared 68 m transition threshold. Far crowns do not cast additional shadows. The current meadow rendering-range option is unchanged. This is an authored geometry budget, not a measured FPS improvement; check the actual rendered transition and Windows frame times before accepting the benchmark.

## Finishing continuation

SouthWhiteYard now uses the existing credited grey plaster PBR set on the actual masonry shell rather than tinting exposed brick. Benchmark wood uses matching photographic albedo, normal, roughness and occlusion rather than a separate reclaimed-wood color resource. Additional domestic shelf, table and wall details are mounted on existing surfaces. Both exterior door leaves now rotate with their collision and respond to the same close-range E ray as other interactables. They start open, sweep-check characters and stop movement if occupied; doors are not persistent state. The automated round-trip check verifies closure, physical ray obstruction and reopening. New bark and asphalt source images remain unacquired; actual visual acceptance and performance are still required.

The existing benchmark plaster tile scale was confirmed against `assets/materials/sources.json` (1 m square). The door regression now places the actual player capsule in the middle of each swing before requesting closure. New acceptance results are required; tests have not been certified by this commit.

## Prop quality audit continuation

Completed run 47593519480 (d5ee20f) reported 9,931 grass placements, 180 meadow cells, 147 benchmark pieces, four grass variants, four public-building round trips and a rendered startup PASS. It still failed overall: graphical editor import exit 134, roof relief assertions (float threshold at 0.36) and stale reusable-scene count (38 vs 39). Corrected roof normal scale to 0.34, preserved the full photographic map set, and updated the scene library gate to validate all four grass variants. Replaced the five civilian car/van solid lower hulls with narrow underbodies, shaped side panels with real circular tyre apertures and return lips (20 arches); no vehicle physics/loot changes. Meadow now uses separate matched near/far meshes at 42m, preserving all authored placements, with both tiers bound to graphics range settings. This reduces distant geometry but is not measured FPS evidence. The graphical editor import failure remains unresolved. New acceptance and visual inspection required.
