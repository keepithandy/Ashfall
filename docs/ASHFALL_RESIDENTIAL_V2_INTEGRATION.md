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
PR #19 is a deferred Briar Creek road-grade candidate (campaign milestone, not current Crossroads scope). PR #20 is a first-pass primitive prop library draft, pending visual review; reuse or refine individual assets only when suitable. Neither is merged by this pass.

No runtime check or Windows playtest is claimed for the new variants.
