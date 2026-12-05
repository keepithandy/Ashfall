# Ashfall — Environment Foundation

Northline's Godot asset package. Development is paused in cleanup mode. This is not a playable build.

## Retained assets

- Seven reusable houses, cottage architectural detail, and eight modular building components. Independent furniture scenes and identified baked furniture/lighting have been stripped; architecture and weathering are retained.
- Four terrain prefabs: Crossroads, Briar Creek, regional heightfield and baked natural ground. Crossroads countryside adds four outer collision-matched fields and the distant tree belt.
- Fifteen standalone nature scenes, saved grass/leaf/stone resources, and recovered landscape generators: Briar Creek cell-batched woodland and Crossroads field mosaic/shelterbelts. The background dressing's utility poles and wires are excluded.
- Required shared materials, textures, shader assets, CC0 material source records, and original Crossroads kit authoring files.

## Open in Godot

Open `project.godot` with the project-pinned engine (4.7.2 in the previous repository workflow). There is intentionally no playable main scene. On Windows, open the project directly or set `GODOT_EXE` to the installed executable before running `Open Godot Editor.cmd`.

Reusable scenes are in `scenes/terrain/`, `scenes/houses/`, `scenes/nature/`, `scenes/crossroads_kit/`, `scenes/extra_dressing/` and `scenes/crossroads_props/`. The checkpoint house and natural ground are retained at their original paths. For Crossroads, use the core terrain and countryside as complementary pieces; for Briar Creek, use the terrain and forest at matching origins. These are assets and generators, not assembled levels. Existing profiles retain road grading and clearing positions without restoring road meshes or gameplay.

## Validation

Run `python3 tests/audit_environment.py` to check package boundaries and literal resource references. Run Godot headless editor import, then `godot --headless --path . --script res://tests/smoke_environment.gd` to load and instantiate the reusable scenes. The environment-foundation workflow is intended to perform both checks. Visual inspection is a separate acceptance step.

## Archive and deferred work

The full prior project is recoverable at commit `3ce86e9128294303c7a7c2c468f3e4243e462deb`; no history is rewritten. Old gameplay, characters, levels, decor libraries, road layout scenes, and reviews remain excluded. Mixed-purpose historical house/prop/nature authoring scripts are archived in that commit rather than reintroduced without separation. Texture deduplication and folder migration are deferred until actual import succeeds; do not delete imported texture companions without checking model reimport behavior.
