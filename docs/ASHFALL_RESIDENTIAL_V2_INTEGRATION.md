# Residential V2 — controlled integration

> **Archived proposal.** The candidate houses and their standalone tests have been retired. See the [residential reset](masterplan/MP04_RESIDENTIAL_RESET.md) for the Crossroads plot layout.
Status: three standalone candidates; live replacement is not approved by evidence yet.

| Model | Footprint | Bedrooms | Dedicated bathroom | Architectural doors |
|---|---|---:|---|---:|
| rural_cottage_v2 | 9 × 10 m | 1 | Bath, WC, basin | 6 |
| family_residence_v2 | 12 × 12 m | 2 | Bath, WC, basin | 8 |
| farmhouse_v2 | 14 × 16 m | 3 | Bath, WC, basin | 10 |

## Replacement order
1. Start with a white 9 × 10 m shell matching the cottage footprint, preferably WornWhiteHouse. Preserve SouthWhiteYard as the old comparison.
2. Family and farmhouse are larger than existing shells; do not automatically replace any house. Survey lot boundaries, terrain, fence gates, paths and roof/vegetation clearances; revise lot fit or design a smaller variant.
3. Before a live swap, adapt InteriorFinishing to avoid duplicate fixtures and register site-qualified door IDs, the existing cabinet stock target, letter, switches and interior audio zone. Keep house node names, terrain and existing expedition IDs unchanged. Preserve randomized source stock and save compatibility.
4. Check actual floor height, both entries, every room, closing/opening doors, occupied swings, furniture clearance, searchable source rays, flashlight visibility and audio transition. Keep an exact-revision rollback path.
5. Only promote verified sites one at a time. Manual focused structural checks are available in tests/smoke_rural_cottage_v2.gd and tests/smoke_residential_large_v2.gd; these are not substitutes for traversal or visual acceptance.

## Drafts
PR #19 and #20 have been reconciled and merged as internal alpha candidates. Briar Creek grading uses the current terrain path and standalone test; the 30 household scenes remain a standalone draft-quality library. No obsolete automatic workflows were restored.

No runtime check or Windows playtest is claimed for the new variants.

## Worn White House integration candidate

`scenes/houses/worn_white_house_v2_candidate.tscn` extends the matching 9 × 10 m cottage. It carries site-qualified door identifiers, the existing bathroom cabinet source ID and a readable household letter. Its registry exposes the cabinet, compartment mechanisms and architectural hinges for a future live adapter. It does not change the active Crossroads scene. Switch, threshold/floor alignment, household detail and audio-zone integration plus continuous traversal and ray validation remain open.

## December 9 — fitted integration candidate

Worn White House now carries the production photographic timber cabinet finish, room-specific unpowered ceiling fittings, kitchen articles, and the detailed half-packed travel case on its authored mattress. The original source IDs and furniture registries are retained. An explicit site-fit method creates collision-matched front and rear thresholds only at the exact original Worn White House placement and yaw. The candidate exports floor, footprint, rear entry and tiled bathroom rectangle metadata for a later live adapter. The focused test instantiates real terrain at the site, probes both approaches, hall and room openings with a capsule, verifies cabinet/letter/switch rays and cycles all six architectural doors. The test has not been executed. No live scene replacement or claim of continuous player-controller traversal, audio, or visual acceptance. Next: run this focused test and resolve any measured clearance failures, then adapt the existing live interior/loot/lighting/audio registries before promotion.

## December 9 — optional live playtest adapter

Use `powershell -ExecutionPolicy Bypass -File .\tools\Play-Ashfall.ps1 -ResidentialV2` from the repository root. This launches the ordinary game with `-- --residential-v2` and the existing separate persistent playtest profile. The normal launcher or F5 still uses the legacy house. During deferred interior construction, the adapter instantiates and fits Worn White House V2 at the original transform, validates its full interaction registry and checks for duplicate IDs, removes the original before physics resumes, and registers the replacement with the live expedition system. Failed fit/registry validation keeps the original. The audio classifier reads the candidate footprint and tiled bathroom rectangle. No mission stock or saved schema changes. This is an opt-in candidate, not a passed promotion gate; no Godot execution or measured runtime acceptance. Dedicated smoke test requires the user argument and uses ephemeral profile storage; the existing default-scene tests remain unchanged. Run standalone site-fit and opt-in full-world tests before making V2 the default.

## December 9 — owner-directed default integration

The owner requested ordinary main-branch development without separate playtest profiles. Worn White House V2 is now selected during normal Crossroads loading, without launch flags, and uses the existing normal recovery profile. No profile files are deleted or migrated. Registry/fit fallback remains. The special -ResidentialV2 launcher option is removed; existing unrelated optional PlaytestProfile switch remains for compatibility. Added a dining chair and four woven curtain sets to the V2 rooms. The focused live integration test and startup rendering gate now target the default world; the exhaustive legacy prefab smoke test explicitly selects its historical geometry only under ephemeral test storage to retain the existing assertions. This legacy test is not evidence of V2 traversal or acceptance. The owner authorized promotion without waiting for runtime validation; Godot execution and frame capture remain outstanding. Next production focus: residential furniture and architectural polish across the village, followed by public interiors.

## Bedroom production pass

Shared bedroom finish now upgrades the eleven legacy residences and the default Worn White V2 cottage, using authored quilt folds and bound hems, existing photographic timber, and physical-looking rail and slat joinery. Legacy beds keep their original geometry names, material assignment, stock clearance and collision. V2 uses the existing solid frame as a collision proxy, hides its block visual, and adds a separate slatted frame and woven fabric materials. No new interactive targets or floor-plan changes. New tests assert finish presence and absence of added collision. Exact cloth intersection, appearance and runtime remain unverified; no Godot run performed.

## Staged architectural joinery and commercial coverage correction

Owner requested staging only while away from the PC. The next development branch upgrades the six V2 architectural door leaves with moving panel joinery and four interior window reveals; collision, hinge identifiers, room plans and lighting remain unchanged. Commercial shelf and crate fitouts now use explicit source metadata instead of runtime-generated sibling names, which can fail to identify repeated objects. Regression assertions require coverage of all six shelves and nineteen crates, plus all six doors and four window openings. No runtime test has been executed. This branch must not be merged without explicit owner authorization.

## Five-room surface production pass

The live Worn White V2 cottage gets differentiated kitchen painted dado, restrained living room stripes, faded bedroom pattern, hall painted dado and plain bathroom plaster. Existing photographic plaster PBR maps drive surface texture; wallpaper patterns are original procedural work. Structural visual box faces are rebuilt into a single ArrayMesh per wall with per-room materials and metre-scaled UVs; original exterior/reveal material and colliders are preserved, with no second wall layer. Original white/green/ochre residences receive fitted partition baseboards along measured existing segments. Modular Blue Sill/Lane Brick remain unchanged in this pass. Dedicated checks assert all five room finishes, structural colliders and legacy trim. Godot execution and visual acceptance remain pending; no new bathroom floor plans introduced. Next priority: actual additional dedicated-room residences rather than more isolated dressing.
