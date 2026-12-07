# Reusable grass patches

Four standalone Godot scenes under `scenes/nature/`:

| Scene suffix | Default footprint | Use |
|---|---|---|
| short_verge | 8 × 3 m | Sidewalks, residential verges |
| meadow | 8 × 6 m | Neglected yards and open fields |
| dry | 6 × 4 m | Weathered ground, abandoned buildings |
| overgrown | 8 × 3 m | Fences, woodland margins |

Drag a scene into a level and adjust its preset, dimensions, placement seed density, terrain mode, maximum slope, road avoidance and low-detail option in the Inspector. Rotate elongated patches to follow a fence or verge. Change the seed for neighboring patches to avoid repetition. The footprint describes clump centers; blades may extend beyond it. Flat local mode is the default and works in any scene. Crossroads terrain mode conforms each clump center to the triangulated central terrain surface. It rejects samples beyond the central terrain, on steep slopes, and inside existing thoroughfare masks with a 0.65 m clearance. Use world-aligned Crossroads terrain and yaw-only patch rotation with unit scale; the mode is not a general mesh or physics raycast. No collision is added.

Each patch groups clumps into a MultiMesh per used variant, reusing the existing shared blade meshes and subtle wind material. Dry blades have a muted straw palette. Low detail uses the existing reduced-geometry meshes without moving clumps. Shadows are disabled as for the original clump. Actual rendering cost and night readability require a representative level playtest.

The environment smoke test instantiates all four scenes and checks geometry, placement bounds, seed repeatability, LOD placement, Crossroads surface height and road exclusion. Crossroads placement, monsters, gameplay and lighting are unchanged in this asset-only pass.

## Nature Painter foundation

Use the four scenes as editable brush stamps. Move or rotate them in the editor; in Crossroads mode the generated clumps update after transform changes. Change density and seed to vary the coverage. This is an inspector-based stamp workflow, not a viewport painting plugin. It does not automatically distribute vegetation across the map, exclude arbitrary buildings or newly authored paths, or sample outside the central Crossroads terrain. Keep the road mask enabled and manually check sidewalks, doors and structures before shipping placements.
