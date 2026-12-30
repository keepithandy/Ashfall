> [Crossroads archive](archive/crossroads/README.md) · Development closed. Earlier priorities and pending checks are historical.

# Ashfall — The Woodland Update

Phase 01 landscape production candidate. Original 18-hill mountain layout, ground mesh, roads, mission layout, weather, flashlight, loot, threat and saves remain unchanged.

- Mountain forest infill: deterministic jittered habitat sampling with irregular noise-shaped clearings, grade and road exclusion, global spatial spacing, and independent per-quadrant caps (up to 1,920 added trees; actual count requires Godot). Retains the existing far tree belt and prior mountain woodland patches.
- Village woodland: up to 44 additional real tree instances placed beside existing stands, outside roads, property approaches and reserved service footprints; same foliage, root and collision system as existing local trees.
- Forest floor: generated countryside canopy mask stamped from actual tree placements; central mask retained with explicit bounds; existing photographic forest_ground_05 and gravel_ground_01 PBR maps blend leaf litter, exposed earth and stony patches by canopy coverage, slope and spatial variation. Stone material is reused gravel, not a newly scanned bedrock texture.
- Performance: new original low-detail branched canopy meshes with two species and two variants, 64 m spatial batches, complementary 115 m distance tiers; distant decorative trees retain no collision or shadows. Existing high-detail trees retain their normal behavior. No increase in terrain triangle density.
- Validation: focused background test extended to check counts, ground alignment, road exclusion and LOD thresholds. No test run, engine capture, actual placement count or measured FPS is claimed. Windows visual and traversal acceptance and performance benchmark are outstanding; full CI remains manual-only.
- Next Phase 01 work: verify landscape in game, then controlled Worn White House residential V2 integration and interiors.

Review in editor inspection light and in the actual night scene; distinguish silhouettes, terrain textures, visible canopy density, and frame time. Do not treat screenshot concept references as rendered results.
