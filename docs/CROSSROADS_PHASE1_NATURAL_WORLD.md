> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Crossroads — Phase 1 natural world pass

Owner playtest feedback (December 5, 2026): Crossroads still resembles a burned-out wasteland. Direction: a recently abandoned rural settlement with living vegetation, healthy woodland silhouettes and believable everyday natural detail. Keep restrained color, intact buildings, navigation and the extraction loop. Do not solve the atmosphere with neon green grass or a global light change.

## Implementation

- Crossroads-only full-volume pine and broadleaf crowns. Seeded irregular branch-direction lobes, vertex-colored foliage and matte materials replace the sparse pine needle silhouette. Retain the existing local trunk and collision. Nearby woodland uses 232 placement attempts instead of 180, with approximately two-thirds of non-dead choices deciduous; dead silhouettes selected once per 29 attempts. This is procedural mesh geometry, not final scanned photorealistic foliage.
- Far shelterbelts and woodland use separate simplified one-mesh tree silhouettes including trunks, batched per existing spatial cell. Mix pine and broadleaf instead of repeating bare trees. Countryside and orchards use the fuller crowns too. Existing source prefabs are unchanged.
- Increase grass placement attempts from 5,100 to 8,500, concentrating the added growth along the inhabited village margins. Muted olive grass shading becomes more continuous; retain soil, mud, crop and path variation. No global sun change; the road glare fix is retained.
- Cluster low herbs with occasional ivory flowers, ferns, woodland mushrooms, restrained reeds and existing weathered stone scatter. Uses deterministic local spatial batches and short visibility distances. Exclude road corridors, structure footprints, approach paths and service areas; no new collision on soft low ground cover. Existing local tree trunks remain collidable.
- New acceptance checks for living tree diversity, crown volumes, dead-tree share, meadow and understory populations and all existing traversal/mission invariants.

## Verification

Implementation commits 8cfe10b and ef54092 were pushed to main for owner playtesting, continuing the established playtest workflow. Placement attempts are not actual placed counts; read CROSSROADS_NATURE_RECEIPT and CROSSROADS_UNDERSTORY in CI. Current candidate requires runtime and Windows visual acceptance. Do not claim an FPS improvement or photorealistic assets from code alone. Confirm that the sky, road and structure fixes are preserved, shadows remain appropriate, and there are no oversized opaque crown artifacts or vegetation intersecting houses, paths or objectives. Compare arrival road, orchard, house approaches, forest edges and far horizon from the actual game. Any residual low-poly appearance requires an asset quality pass rather than indiscriminately increasing density.

No changes to loot, combat, extraction, progression, other maps, terrain collision or the existing survival save format. 
