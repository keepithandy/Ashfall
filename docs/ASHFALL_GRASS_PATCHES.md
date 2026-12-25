# Reusable grass patches

The five presets share a [development script](../dev/reviews/vegetation/ashfall_grass_patch.gd). The old standalone scenes have been retired. To inspect grass coverage on a flat field, open the [grass review](../dev/reviews/vegetation/grass_coverage_review.tscn) and press **F6**.

| Inspector preset | Suggested footprint | Use |
|---|---|---|
| Short verge | 8 × 3 m | Sidewalks, residential verges |
| Dense meadow | 8 × 6 m | Neglected yards and open fields |
| Dry grass | 6 × 4 m | Weathered ground, abandoned buildings |
| Overgrown edge | 8 × 3 m | Fences, woodland margins |
| Woodland understory | 8 × 6 m | Ferns, sedges and mixed grass |

For an isolated test, attach the development script to a Node3D. Choose a preset and set width and depth in the Inspector. The default size is 8 by 6 m. The footprint describes clump centres, so blades can extend beyond it. Flat local mode is the default. Crossroads terrain mode samples the central terrain mesh and rejects steep slopes, sites outside the mesh and points within 0.65 m of a road. Use unit scale and rotate only around the vertical axis. Patches add no collision.

Each patch groups clumps into a MultiMesh per used variant, reusing the existing shared blade meshes and subtle wind material. Dry blades have a muted straw palette. Low detail uses reduced grass geometry without moving clumps; fern and sedge geometry is reused unchanged. The woodland stamp uses existing production understory meshes, not new placeholder foliage. Shadows are disabled as for the original clump. Actual rendering cost and night readability require a representative level playtest.

The [environment smoke test](../tests/smoke_environment.gd) exercises all five presets. It checks geometry, placement bounds, seed repeatability, LOD placement, stable density thinning, exclusion masks, woodland geometry, Crossroads surface height and road exclusion.

## Nature Painter foundation

Move and rotate the Node3D in the editor to position each stamp. Change density to thin a layout without reshuffling its remaining plants, or change the seed for a fresh layout. Add local X/Z Rect2 exclusion masks in the Inspector for foundations and door approaches. Remove a mask to restore its plants. Keep the road mask enabled and manually check sidewalks, doors and structures.
