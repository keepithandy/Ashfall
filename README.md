# Ashfall — Environment Foundation

Northline's clean Godot asset package for the extraction survival horror rebuild.

## Retained

- Reusable Crossroads, regional and Briar Creek terrain scenes and height profiles, plus the original natural ground mesh.
- Original house scenes and modular architectural kit, including their required material and texture dependencies.
- Trees, shrubs, ferns, reeds, rocks, fallen logs, stumps, roots, fungi, grass and other natural assets.

## Open in Godot

Open `project.godot` in the editor. This is an asset foundation, not a playable build. There is intentionally no main scene. Open or instance reusable terrain from `scenes/terrain/`, houses from `scenes/houses/` and nature assets from `scenes/nature/`, `scenes/extra_dressing/` and `scenes/crossroads_props/`. The checkpoint house remains at `scenes/checkpoint_house.tscn`. Grass, leaf litter and stone resources are under `assets/crossroads_integration/vegetation/`.

## Reset scope

Former assembled levels, gameplay and non-natural standalone prop libraries, old reviews, and obsolete scene tests are excluded from this branch. Explicit furniture scene instances were removed from the houses; baked architectural and interior details are retained with their original geometry. The previous complete project remains accessible at commit 3ce86e9128294303c7a7c2c468f3e4243e462deb. No history is rewritten.

Godot editor import and visual inspection are required before treating this foundation as runtime-validated.
