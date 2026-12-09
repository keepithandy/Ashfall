# Reusable grass patches

Five standalone Godot scenes under `scenes/nature/`:

| Scene suffix | Default footprint | Use |
|---|---|---|
| short_verge | 8 × 3 m | Sidewalks, residential verges |
| meadow | 8 × 6 m | Neglected yards and open fields |
| dry | 6 × 4 m | Weathered ground, abandoned buildings |
| overgrown | 8 × 3 m | Fences, woodland margins |
| woodland | 8 × 6 m | Ferns, sedges and mixed grass |

Drag a scene into a level and adjust its preset, dimensions, placement seed, density, terrain mode, maximum slope, road avoidance and low-detail option in the Inspector. Rotate elongated patches to follow a fence or verge. Change the seed for neighboring patches to avoid repetition. The footprint describes clump centers; blades may extend beyond it. Flat local mode is the default and works in any scene. Crossroads terrain mode conforms each clump center to the triangulated central terrain surface. It rejects samples beyond the central terrain, on steep slopes, and inside existing thoroughfare masks with a 0.65 m clearance. Use world-aligned Crossroads terrain and yaw-only patch rotation with unit scale; the mode is not a general mesh or physics raycast. No collision is added.

Each patch groups clumps into a MultiMesh per used variant, reusing the existing shared blade meshes and subtle wind material. Dry blades have a muted straw palette. Low detail uses reduced grass geometry without moving clumps; fern and sedge geometry is reused unchanged. The woodland stamp uses existing production understory meshes, not new placeholder foliage. Shadows are disabled as for the original clump. Actual rendering cost and night readability require a representative level playtest.

The environment smoke test instantiates all five scenes and checks geometry, placement bounds, seed repeatability, LOD placement, stable density thinning, full exclusion masks, mixed woodland geometry, Crossroads surface height and road exclusion. Crossroads placement, monsters, gameplay and lighting are unchanged in this asset-only pass.

## Nature Painter foundation

Use the five scenes as editable brush stamps. Move or rotate them in the editor; in Crossroads mode the generated clumps update after transform changes. Change density to thin an existing layout without reshuffling the remaining plants, or change seed for a fresh layout. Add local X/Z Rect2 exclusion masks in the Inspector for foundations and door approaches; remove a mask to restore its original plants. This is an inspector-based stamp workflow, not a viewport painting plugin. It does not automatically distribute vegetation across the map, automatically detect arbitrary buildings or newly authored paths, or sample outside the central Crossroads terrain. Keep the road mask enabled and manually check sidewalks, doors and structures before shipping placements.
