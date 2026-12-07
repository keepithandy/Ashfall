# Reusable grass patches

Four standalone Godot scenes under `scenes/nature/`:

| Scene suffix | Default footprint | Use |
|---|---|---|
| short_verge | 8 × 3 m | Sidewalks, residential verges |
| meadow | 8 × 6 m | Neglected yards and open fields |
| dry | 6 × 4 m | Weathered ground, abandoned buildings |
| overgrown | 8 × 3 m | Fences, woodland margins |

Drag a scene into a level and adjust its preset, dimensions, placement seed and low-detail option in the Inspector. Rotate elongated patches to follow a fence or verge. Change the seed for neighboring patches to avoid repetition. The footprint describes clump centers; blades may extend beyond it. Place on reasonably flat ground or use smaller patches on slopes: these scenes do not raycast or conform to terrain. No collision is added.

Each patch groups clumps into a MultiMesh per used variant, reusing the existing shared blade meshes and subtle wind material. Dry blades have a muted straw palette. Low detail uses the existing reduced-geometry meshes without moving clumps. Shadows are disabled as for the original clump. Actual rendering cost and night readability require a representative level playtest.

The environment smoke test instantiates all four scenes and checks geometry, placement bounds, seed repeatability and LOD placement. Crossroads placement, monsters, gameplay and lighting are unchanged in this asset-only pass.
