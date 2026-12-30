> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads — Phase 1 everyday rural environment

Owner requested continuation of the recovered natural-world, abandoned vehicle, roadside, residential, commercial, material and atmosphere plans. These additions are a world-building pass, not a complete production-art sign-off. The current playable extraction, survival and enemy logic is preserved.

## Authored additions

- Six static vehicles: two saloons, two hatchbacks, a delivery van and an agricultural tractor, in addition to the already-authored workshop truck and farm trailer. Sectional body meshes, tapered cabins, roof and window seals, wheels/hubs, tractor tread, mirrors, grilles, light lenses and bumpers. Subtle surface grain and grade-sampled wheel support. Not drivable, searchable or final art. Dark tinted opaque car glazing does not expose a detailed interior. New parked positions are deliberately outside road lanes and entrance routes. All six receive conservative collision envelopes and plant exclusion.
- Three small accessible household tool shelters: grounded slabs, open doorways, wood/batten walls, corrugated roofs, storage shelves and garden tools. No new loot.
- Twelve property-specific hedgerow/litter compositions, seasonal low shrubs and fallen leaves, selected bicycles and wheeled household bins. Counts vary with exclusions. Existing fences, roadside mailboxes and street circulation remain intact.
- Twelve beds receive folded linen; three domestic wash basins sit on existing cabinets, not a complete bathroom system. Residential plaster bump, AO and roughness are softened using local material copies; existing shared assets and house geometry remain intact. Glazing becomes less mirror-like. Five commercial spaces receive static wall clocks.
- Four positional woodland ambience emitters reuse the existing optional forest clip at low volume, with indoor attenuation and distance-controlled playback. They do not create gameplay sound events or pretend to be new recorded bird/insect assets. Tool shelters receive indoor audio classification.

## Acceptance

The new tests require six vehicles, 24 wheels, one tractor, three shelters, unobstructed capsule samples through each shelter entrance, minimum hedgerow/litter/bicycle/bin populations, 12 bed linen additions and four woodland emitters. Existing mission, road, house, flora, import and rendered startup acceptance remains. These are test definitions, not passed results. Use owner Windows playtesting to inspect actual silhouettes, tire contact, glass, textures, plant/prop intersections, shed access, movement, ambient mix and frame times.

## Still open

Full production-quality vehicle geometry (wheel arches, detailed cabin interiors, variant texture sets), credible leafy tree assets and bark, new natural props/organic textures, road repair and public infrastructure variants, bathroom layouts and functional doors, more complete commercial props, distinct recorded nature sounds, performance optimization, and complete visual acceptance. Keep deterioration selective: abandoned civilization, living nature. No widespread wreckage or burnt vegetation merely for atmosphere. Historical decorative models have not been restored wholesale; assess source and quality before reuse.

## Additional engineering evidence

Prior revision 716d087, run 47589977303: actual logs record 64 pines, 123 broadleaf trees and 7 bare trees (194 total), 6,442 meadow placements and 1,113 understory placements (759 herbs, 148 ferns, 71 fungi, 74 reeds, 61 stones). The rendered startup frame had 96/96 lit samples and luminance range 0.726; the headless walk printed PASS, but 136 leaked Node3D instances and resulting path errors at shutdown failed the physics gate. Graphical import also failed; other listed core gates passed. The destination and wayfinding box helpers allocated an unattached Node3D then replaced the reference when creating a solid StaticBody3D; both now allocate exactly one group. This addresses a concrete leak source, not proof all leaks are gone. No acceptance checks removed; new candidate requires fresh evidence. The first two new environmental commits passed script checks, with full tests outstanding at review time.

## Village infill continuation

Added a modest walk-in community hall in the central east-side gap, a meeting green with public benches, a northbound bus shelter and four terrain-following pedestrian strips including a collision-matched hall threshold ramp. Break the existing visual runoff strips at the two public road crossings; reserve their footprints from the vegetation generators. The hall has a meeting table, notices, glazing, roof and indoor audio classification. No mission objects or additional loot. These locations were selected to fill existing gaps without changing the established home plots, five supply destinations or road geometry. New regression checks assert counts and sample hall entry clearance. All models remain procedural, pending rendered review and full exact-revision CI.


## Completion hold

No new destinations in this pass. Add collision-matched tool-shelter entrance ramps, reserve the approach footprints and close the community hall gable ends. Add player-controller round trips for the three existing tool shelters and community hall, with indoor/outdoor audio assertions. These supplement static capsule checks. Tests are authored, not yet certified on the new head. The previously reported vehicle and yard counts are confirmed on 9d52f9b; exact new head and Windows visual acceptance remain open.
