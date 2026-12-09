# Residential V2 — controlled integration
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
